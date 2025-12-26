#!/bin/bash

# Script to generate docker-compose.yml dynamically based on NUM_VALIDATORS and NUM_RPC_NODES
# This creates a docker-compose.yml file that supports any number of validators and RPC nodes

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Load environment variables from .env if it exists
if [ -f "$PROJECT_DIR/.env" ]; then
    source "$PROJECT_DIR/.env"
fi

# Set defaults
NUM_VALIDATORS=${NUM_VALIDATORS:-2}
NUM_RPC_NODES=${NUM_RPC_NODES:-1}
CHAIN_ID=${CHAIN_ID:-2024}
NETWORK_ID=${NETWORK_ID:-2024}

echo "Generating docker-compose.yml..."
echo "  Validators: ${NUM_VALIDATORS}"
echo "  RPC Nodes: ${NUM_RPC_NODES}"

# Backup existing docker-compose.yml
if [ -f "$PROJECT_DIR/docker-compose.yml" ]; then
    cp "$PROJECT_DIR/docker-compose.yml" "$PROJECT_DIR/docker-compose.yml.backup.$(date +%s)"
fi

# Generate docker-compose.yml
cat > "$PROJECT_DIR/docker-compose.yml" <<EOF
services:
EOF

# Generate validator services
# Validators start from port 8547 (RPC node uses fixed port 8545)
for i in $(seq 1 $NUM_VALIDATORS); do
    HTTP_PORT=$((8547 + (i - 1) * 2))
    WS_PORT=$((8548 + (i - 1) * 2))
    P2P_PORT=$((30303 + (i - 1)))
    IP_ADDRESS="172.20.0.$((9 + i))"
    VALIDATOR_ADDRESS_VAR="VALIDATOR${i}_ADDRESS"
    VALIDATOR_ADDRESS="${!VALIDATOR_ADDRESS_VAR}"
    
    # Default address if not set
    if [ -z "$VALIDATOR_ADDRESS" ]; then
        case $i in
            1) VALIDATOR_ADDRESS="0x58442e5F81dF6Ee374B1a5a4835019EAD3968223" ;;
            2) VALIDATOR_ADDRESS="0x72617972142c685419F024032f55dD411247EF7a" ;;
            *) VALIDATOR_ADDRESS="0x0000000000000000000000000000000000000000" ;;
        esac
    fi
    
    # Bootnode for validators after the first one
    BOOTNODE_FLAG=""
    if [ $i -gt 1 ]; then
        BOOTNODE_IP="172.20.0.10"
        BOOTNODE_PORT="30303"
        BOOTNODE_FLAG="--bootnodes=\$\${VALIDATOR1_BOOTNODE:-enode://e0a241e63a03f8b24bfc9179dd57521e55905a00b231fc2c6911dd5dab29f63b84c17ede2fa54432cd75e27fe1d258fcdd9886b605e024dfcbe42c6a279ca294@${BOOTNODE_IP}:${BOOTNODE_PORT}}"
    fi
    
    DEPENDS_ON=""
    if [ $i -gt 1 ]; then
        DEPENDS_ON="    depends_on:
      - validator-1"
    fi
    
    cat >> "$PROJECT_DIR/docker-compose.yml" <<VALIDATOR_EOF

  # Validator Node ${i}
  validator-${i}:
    image: ethereum/client-go:v1.13.5
    container_name: src-chain-validator-${i}
    env_file:
      - .env
    entrypoint: ["/bin/sh", "-c"]
    command:
      - |
        echo "\$\$VALIDATOR_PASSWORD" > /data/password.txt &&
        exec geth --datadir=/data --networkid=\$\${NETWORK_ID:-${NETWORK_ID}} --http --http.addr=0.0.0.0 --http.port=8545 --http.api=eth,net,web3,personal,admin,miner,txpool --http.corsdomain=* --http.vhosts=* --ws --ws.addr=0.0.0.0 --ws.port=8546 --ws.api=eth,net,web3,personal,admin,miner,txpool --ws.origins=* --allow-insecure-unlock --mine --miner.etherbase=\$\${${VALIDATOR_ADDRESS_VAR}:-${VALIDATOR_ADDRESS}} --unlock=\$\${${VALIDATOR_ADDRESS_VAR}:-${VALIDATOR_ADDRESS}} --password=/data/password.txt --nodiscover --maxpeers=$((NUM_VALIDATORS + NUM_RPC_NODES - 1)) --port=30303 ${BOOTNODE_FLAG} --ipcdisable
    ports:
      - "${HTTP_PORT}:8545"
      - "${WS_PORT}:8546"
      - "${P2P_PORT}:30303"
    volumes:
      - ./validator${i}-data:/data
      - ./config/genesis.json:/data/genesis.json:ro
    networks:
      src-chain:
        ipv4_address: ${IP_ADDRESS}
${DEPENDS_ON}
    environment:
      - NODE_NAME=validator-${i}
VALIDATOR_EOF
done

# Generate RPC node services
# RPC node-1 always uses fixed port 8545
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    for i in $(seq 1 $NUM_RPC_NODES); do
        # RPC node-1 uses fixed port 8545
        # Additional RPC nodes use ports after validators
        # Validators use: HTTP 8547,8549,8551... and WS 8548,8550,8552...
        # Last validator WS port: 8548 + (NUM_VALIDATORS-1)*2
        if [ "$i" -eq 1 ]; then
            HTTP_PORT=8545
            WS_PORT=8546
        else
            # Additional RPC nodes start after last validator WS port
            # Last validator WS: 8548 + (NUM_VALIDATORS-1)*2
            # RPC node-i HTTP: last_validator_ws + 1 + (i-2)*2
            LAST_VALIDATOR_WS=$((8548 + (NUM_VALIDATORS - 1) * 2))
            HTTP_PORT=$((LAST_VALIDATOR_WS + 1 + (i - 2) * 2))
            WS_PORT=$((HTTP_PORT + 1))
        fi
        # P2P ports: Validators use 30303, 30304, 30305, ... (30303 + (i-1))
        # RPC nodes use: 30303 + NUM_VALIDATORS, 30303 + NUM_VALIDATORS + 1, ...
        P2P_PORT=$((30303 + NUM_VALIDATORS + (i - 1)))
        
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            SERVICE_NAME="rpc-node"
            CONTAINER_NAME="src-chain-rpc-node"
            DATA_DIR="rpc-node-data"
        else
            SERVICE_NAME="rpc-node-${i}"
            CONTAINER_NAME="src-chain-rpc-node-${i}"
            DATA_DIR="rpc-node${i}-data"
        fi
        
        IP_ADDRESS="172.20.0.$((9 + NUM_VALIDATORS + i))"
        BOOTNODE_IP="172.20.0.10"
        BOOTNODE_PORT="30303"
        
        cat >> "$PROJECT_DIR/docker-compose.yml" <<RPC_EOF

  # RPC Node ${i} (Non-validator)
  ${SERVICE_NAME}:
    image: ethereum/client-go:v1.13.5
    container_name: ${CONTAINER_NAME}
    env_file:
      - .env
    command:
      - --datadir=/data
      - --networkid=\${NETWORK_ID:-${NETWORK_ID}}
      - --http
      - --http.addr=0.0.0.0
      - --http.port=8545
      - --http.api=eth,net,web3,personal,admin,txpool
      - --http.corsdomain=*
      - --http.vhosts=*
      - --ws
      - --ws.addr=0.0.0.0
      - --ws.port=8546
      - --ws.api=eth,net,web3,personal,admin,txpool
      - --ws.origins=*
      - --allow-insecure-unlock
      - --nodiscover
      - --maxpeers=$((NUM_VALIDATORS + NUM_RPC_NODES - 1))
      - --port=30303
      - --bootnodes=\${VALIDATOR1_BOOTNODE:-enode://e0a241e63a03f8b24bfc9179dd57521e55905a00b231fc2c6911dd5dab29f63b84c17ede2fa54432cd75e27fe1d258fcdd9886b605e024dfcbe42c6a279ca294@${BOOTNODE_IP}:${BOOTNODE_PORT}}
      - --ipcdisable
    ports:
      - "${HTTP_PORT}:8545"
      - "${WS_PORT}:8546"
      - "${P2P_PORT}:30303"
    volumes:
      - ./${DATA_DIR}:/data
      - ./config/genesis.json:/data/genesis.json:ro
    networks:
      src-chain:
        ipv4_address: ${IP_ADDRESS}
    depends_on:
      - validator-1
    environment:
      - NODE_NAME=${SERVICE_NAME}
RPC_EOF
    done
fi

# Add networks section
cat >> "$PROJECT_DIR/docker-compose.yml" <<NETWORK_EOF

networks:
  src-chain:
    driver: bridge
    ipam:
      config:
        - subnet: 172.20.0.0/16
NETWORK_EOF

echo "✓ docker-compose.yml generated successfully"
echo ""
echo "Generated services:"
for i in $(seq 1 $NUM_VALIDATORS); do
    echo "  - validator-${i}"
done
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    for i in $(seq 1 $NUM_RPC_NODES); do
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            echo "  - rpc-node"
        else
            echo "  - rpc-node-${i}"
        fi
    done
fi
echo ""

