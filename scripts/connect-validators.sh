#!/bin/bash

# Script to connect validators as peers using HTTP RPC
# This script connects all nodes (validator-1, validator-2, and RPC node) to each other
# so they can sync blocks and maintain consensus

set -e  # Exit on error

echo "========================================="
echo "Connecting SRC Chain Nodes"
echo "========================================="
echo ""

# Wait for nodes to be ready
echo "Waiting for nodes to be ready..."
sleep 5

# Get validator-1 enode via HTTP RPC
VALIDATOR1_ENODE=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
  python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@172.20.0.10:') if enode else '')" 2>/dev/null)

if [ -z "$VALIDATOR1_ENODE" ]; then
    echo "✗ Failed to get validator-1 enode"
    echo "  Make sure validator-1 is running and RPC is accessible"
    exit 1
fi

echo "Validator-1 enode: $VALIDATOR1_ENODE"

# Get validator-2 enode via HTTP RPC
VALIDATOR2_ENODE=$(curl -s -X POST http://localhost:8547 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
  python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@172.20.0.11:') if enode else '')" 2>/dev/null)

echo "Validator-2 enode: $VALIDATOR2_ENODE"

# Connect validator-2 to validator-1
RESULT1=$(curl -s -X POST http://localhost:8547 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$VALIDATOR1_ENODE\"],\"id\":1}")

# Connect validator-1 to validator-2
RESULT2=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$VALIDATOR2_ENODE\"],\"id\":1}")

# Check connection results
if echo "$RESULT1" | grep -q '"result":true' && echo "$RESULT2" | grep -q '"result":true'; then
    echo "✓ Validators connected successfully"
else
    echo "✗ Failed to connect validators"
    echo "Result 1: $RESULT1"
    echo "Result 2: $RESULT2"
    echo ""
    echo "Troubleshooting:"
    echo "  - Check if containers are running: docker ps"
    echo "  - Check if RPC is accessible: curl http://localhost:8545"
    exit 1
fi

# Verify connection
echo ""
echo "Verifying validator connections..."
sleep 3
PEERS1=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}' | \
  python3 -c "import sys, json; print(len(json.load(sys.stdin).get('result', [])))" 2>/dev/null || echo "0")

PEERS2=$(curl -s -X POST http://localhost:8547 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}' | \
  python3 -c "import sys, json; print(len(json.load(sys.stdin).get('result', [])))" 2>/dev/null || echo "0")

echo "  Validator-1 peer count: $PEERS1"
echo "  Validator-2 peer count: $PEERS2"

if [ "$PEERS1" -eq "0" ] || [ "$PEERS2" -eq "0" ]; then
    echo "⚠ Warning: Validators show 0 peers. Connections may not be established."
    echo "  This can happen if nodes are on different networks or firewall is blocking."
fi

# Connect RPC node to validators
echo ""
echo "Connecting RPC node to validators..."

# Get RPC node enode
RPC_NODE_ENODE=$(curl -s -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
  python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@172.20.0.12:') if enode else '')" 2>/dev/null)

if [ -n "$RPC_NODE_ENODE" ]; then
    echo "RPC node enode: $RPC_NODE_ENODE"
    
    # Connect RPC node to validator-1
    RESULT3=$(curl -s -X POST http://localhost:8549 \
      -H "Content-Type: application/json" \
      -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$VALIDATOR1_ENODE\"],\"id\":1}")
    
    # Connect RPC node to validator-2
    RESULT4=$(curl -s -X POST http://localhost:8549 \
      -H "Content-Type: application/json" \
      -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$VALIDATOR2_ENODE\"],\"id\":1}")
    
    # Connect validators to RPC node
    curl -s -X POST http://localhost:8545 \
      -H "Content-Type: application/json" \
      -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$RPC_NODE_ENODE\"],\"id\":1}" > /dev/null
    
    curl -s -X POST http://localhost:8547 \
      -H "Content-Type: application/json" \
      -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$RPC_NODE_ENODE\"],\"id\":1}" > /dev/null
    
    if echo "$RESULT3" | grep -q '"result":true' && echo "$RESULT4" | grep -q '"result":true'; then
        echo "✓ RPC node connected successfully"
    else
        echo "⚠ RPC node connection may have issues"
        echo "Result 3: $RESULT3"
        echo "Result 4: $RESULT4"
    fi
    
    # Check RPC node peer count
    echo ""
    echo "Verifying RPC node connections..."
    sleep 3
    PEERS_RPC=$(curl -s -X POST http://localhost:8549 \
      -H "Content-Type: application/json" \
      -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}' | \
      python3 -c "import sys, json; print(len(json.load(sys.stdin).get('result', [])))" 2>/dev/null || echo "0")
    
    echo "  RPC node peer count: $PEERS_RPC"
    
    if [ "$PEERS_RPC" -eq "0" ]; then
        echo "⚠ Warning: RPC node shows 0 peers. It cannot sync without peers."
        echo "  The RPC node will remain at block 0 until it connects to validators."
    fi
else
    echo "⚠ Failed to get RPC node enode (node may still be starting)"
    echo "  Wait a few seconds and run this script again: ./scripts/connect-validators.sh"
fi

echo ""
echo "========================================="
echo "Connection Summary"
echo "========================================="
echo "Validator-1 peers: $PEERS1"
echo "Validator-2 peers: $PEERS2"
echo "RPC node peers: ${PEERS_RPC:-0}"
echo ""

# Final verification
if [ "$PEERS1" -gt "0" ] && [ "$PEERS2" -gt "0" ] && [ "${PEERS_RPC:-0}" -gt "0" ]; then
    echo "✓ All nodes are connected!"
    echo ""
    echo "The RPC node should start syncing blocks now."
    echo "Check sync status with: npm run test-chain"
else
    echo "⚠ Some nodes are not connected. Run this script again:"
    echo "  ./scripts/connect-validators.sh"
fi
echo ""

