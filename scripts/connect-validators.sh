#!/bin/bash

# Script to connect validators as peers using HTTP RPC
# This script connects all nodes (validators and RPC nodes) to each other
# so they can sync blocks and maintain consensus

set -e  # Exit on error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Load environment variables from .env if it exists
if [ -f "$PROJECT_DIR/.env" ]; then
    source "$PROJECT_DIR/.env"
fi

# Set defaults
NUM_VALIDATORS=${NUM_VALIDATORS:-2}
NUM_RPC_NODES=${NUM_RPC_NODES:-1}

echo "========================================="
echo "Connecting SRC Chain Nodes"
echo "========================================="
echo "Configuration: ${NUM_VALIDATORS} validator(s), ${NUM_RPC_NODES} RPC node(s)"
echo ""

# Wait for nodes to be ready
echo "Waiting for nodes to be ready..."
sleep 5

# Function to get enode for a node
get_enode() {
    local node_type=$1  # "validator" or "rpc"
    local index=$2
    local rpc_port=$3
    local ip_address=$4
    
    local enode=$(curl -s -X POST "http://localhost:${rpc_port}" \
      -H "Content-Type: application/json" \
      -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
      python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@${ip_address}:') if enode else '')" 2>/dev/null)
    
    echo "$enode"
}

# Function to add peer
add_peer() {
    local rpc_port=$1
    local enode=$2
    
    curl -s -X POST "http://localhost:${rpc_port}" \
      -H "Content-Type: application/json" \
      -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$enode\"],\"id\":1}"
}

# Function to get peer count
get_peer_count() {
    local rpc_port=$1
    
    curl -s -X POST "http://localhost:${rpc_port}" \
      -H "Content-Type: application/json" \
      -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}' | \
      python3 -c "import sys, json; print(len(json.load(sys.stdin).get('result', [])))" 2>/dev/null || echo "0"
}

# Collect validator enodes
echo "Collecting validator enodes..."
declare -a VALIDATOR_ENODES
declare -a VALIDATOR_PORTS
declare -a VALIDATOR_IPS

for i in $(seq 1 $NUM_VALIDATORS); do
    # Validators start from port 8547 (RPC node uses fixed port 8545)
    PORT=$((8547 + (i - 1) * 2))
    IP="172.20.0.$((9 + i))"
    
    VALIDATOR_PORTS[$i]=$PORT
    VALIDATOR_IPS[$i]=$IP
    
    echo "Getting validator-${i} enode (port ${PORT})..."
    ENODE=$(get_enode "validator" $i $PORT $IP)
    
    if [ -z "$ENODE" ]; then
        echo "✗ Failed to get validator-${i} enode"
        echo "  Make sure validator-${i} is running and RPC is accessible on port ${PORT}"
        exit 1
    fi
    
    VALIDATOR_ENODES[$i]=$ENODE
    echo "  Validator-${i} enode: $ENODE"
done

# Connect validators to each other (mesh network)
echo ""
echo "Connecting validators to each other..."
SUCCESS_COUNT=0
TOTAL_CONNECTIONS=0

for i in $(seq 1 $NUM_VALIDATORS); do
    for j in $(seq 1 $NUM_VALIDATORS); do
        if [ $i -ne $j ]; then
            TOTAL_CONNECTIONS=$((TOTAL_CONNECTIONS + 1))
            RESULT=$(add_peer ${VALIDATOR_PORTS[$i]} "${VALIDATOR_ENODES[$j]}")
            if echo "$RESULT" | grep -q '"result":true'; then
                SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            fi
        fi
    done
done

if [ $SUCCESS_COUNT -eq $TOTAL_CONNECTIONS ]; then
    echo "✓ All validator connections established ($SUCCESS_COUNT/$TOTAL_CONNECTIONS)"
else
    echo "⚠ Some validator connections failed ($SUCCESS_COUNT/$TOTAL_CONNECTIONS successful)"
fi

# Verify validator connections
echo ""
echo "Verifying validator connections..."
sleep 5  # Increased wait time for connections to establish

declare -a VALIDATOR_PEERS
for i in $(seq 1 $NUM_VALIDATORS); do
    PEER_COUNT=$(get_peer_count ${VALIDATOR_PORTS[$i]})
    VALIDATOR_PEERS[$i]=$PEER_COUNT
    
    # Expected peers: (NUM_VALIDATORS - 1) other validators + NUM_RPC_NODES RPC nodes
    EXPECTED_PEERS=$((NUM_VALIDATORS - 1 + NUM_RPC_NODES))
    if [ "$PEER_COUNT" -lt "$EXPECTED_PEERS" ]; then
        echo "  Validator-${i} peer count: $PEER_COUNT (expected: $EXPECTED_PEERS) ⚠"
    else
        echo "  Validator-${i} peer count: $PEER_COUNT ✓"
    fi
done

# Connect RPC nodes to validators
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    echo ""
    echo "Connecting RPC nodes to validators..."
    
    declare -a RPC_ENODES
    declare -a RPC_PORTS
    declare -a RPC_IPS
    declare -a RPC_PEERS
    
    for i in $(seq 1 $NUM_RPC_NODES); do
        # RPC node-1 always uses fixed port 8545
        # Additional RPC nodes use ports after validators
        # Last validator WS port: 8548 + (NUM_VALIDATORS-1)*2
        # RPC node-i HTTP: last_validator_ws + 1 + (i-2)*2
        if [ "$i" -eq 1 ]; then
            PORT=8545
        else
            LAST_VALIDATOR_WS=$((8548 + (NUM_VALIDATORS - 1) * 2))
            PORT=$((LAST_VALIDATOR_WS + 1 + (i - 2) * 2))
        fi
        IP="172.20.0.$((9 + NUM_VALIDATORS + i))"
        
        RPC_PORTS[$i]=$PORT
        RPC_IPS[$i]=$IP
        
        echo "Getting RPC node-${i} enode (port ${PORT})..."
        ENODE=$(get_enode "rpc" $i $PORT $IP)
        
        if [ -n "$ENODE" ]; then
            RPC_ENODES[$i]=$ENODE
            echo "  RPC node-${i} enode: $ENODE"
            
            # Connect RPC node to all validators
            RPC_SUCCESS=0
            for j in $(seq 1 $NUM_VALIDATORS); do
                RESULT=$(add_peer $PORT "${VALIDATOR_ENODES[$j]}")
                if echo "$RESULT" | grep -q '"result":true'; then
                    RPC_SUCCESS=$((RPC_SUCCESS + 1))
                fi
            done
            
            # Connect all validators to RPC node
            for j in $(seq 1 $NUM_VALIDATORS); do
                add_peer ${VALIDATOR_PORTS[$j]} "$ENODE" > /dev/null
            done
            
            if [ $RPC_SUCCESS -eq $NUM_VALIDATORS ]; then
                echo "  ✓ RPC node-${i} connected to all validators"
            else
                echo "  ⚠ RPC node-${i} connection issues ($RPC_SUCCESS/$NUM_VALIDATORS successful)"
            fi
        else
            echo "  ⚠ Failed to get RPC node-${i} enode (node may still be starting)"
        fi
    done
    
    # Verify RPC node connections
    echo ""
    echo "Verifying RPC node connections..."
    sleep 5  # Increased wait time for connections to establish
    
    for i in $(seq 1 $NUM_RPC_NODES); do
        PEER_COUNT=$(get_peer_count ${RPC_PORTS[$i]})
        RPC_PEERS[$i]=$PEER_COUNT
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            echo "  RPC node peer count: $PEER_COUNT"
        else
            echo "  RPC node-${i} peer count: $PEER_COUNT"
        fi
        
        if [ "$PEER_COUNT" -eq "0" ]; then
            echo "    ⚠ Warning: RPC node-${i} shows 0 peers. It cannot sync without peers."
        fi
    done
fi

# Connection summary
echo ""
echo "========================================="
echo "Connection Summary"
echo "========================================="

for i in $(seq 1 $NUM_VALIDATORS); do
    echo "Validator-${i} peers: ${VALIDATOR_PEERS[$i]}"
done

if [ "$NUM_RPC_NODES" -gt 0 ]; then
    for i in $(seq 1 $NUM_RPC_NODES); do
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            echo "RPC node peers: ${RPC_PEERS[$i]}"
        else
            echo "RPC node-${i} peers: ${RPC_PEERS[$i]}"
        fi
    done
fi

echo ""

# Final verification
ALL_CONNECTED=true
for i in $(seq 1 $NUM_VALIDATORS); do
    if [ "${VALIDATOR_PEERS[$i]}" -eq "0" ]; then
        ALL_CONNECTED=false
        break
    fi
done

if [ "$NUM_RPC_NODES" -gt 0 ]; then
    for i in $(seq 1 $NUM_RPC_NODES); do
        if [ "${RPC_PEERS[$i]}" -eq "0" ]; then
            ALL_CONNECTED=false
            break
        fi
    done
fi

if [ "$ALL_CONNECTED" = true ]; then
    echo "✓ All nodes are connected!"
    echo ""
    echo "Nodes should start syncing blocks now."
    echo "Check sync status with: npm run test-chain"
else
    echo "⚠ Some nodes are not connected. Run this script again:"
    echo "  ./scripts/connect-validators.sh"
    echo ""
    echo "Troubleshooting:"
    echo "  - Check if containers are running: docker ps"
    echo "  - Check if RPC is accessible: curl http://localhost:8545"
    echo "  - Wait a few seconds for nodes to fully start, then retry"
fi
echo ""

