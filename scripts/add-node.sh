#!/bin/bash

# Script to add a new node to the SRC Chain network
# Usage: ./scripts/add-node.sh <node-name> <node-type> [validator-address]
# Example: ./scripts/add-node.sh validator-3 validator 0xYourAddress
# Example: ./scripts/add-node.sh rpc-node-2 rpc

set -e

NODE_NAME=$1
NODE_TYPE=$2
VALIDATOR_ADDRESS=$3

if [ -z "$NODE_NAME" ] || [ -z "$NODE_TYPE" ]; then
    echo "Usage: $0 <node-name> <node-type> [validator-address]"
    echo ""
    echo "Node types:"
    echo "  validator - Validator node (requires validator-address)"
    echo "  rpc       - RPC-only node"
    echo ""
    echo "Examples:"
    echo "  $0 validator-3 validator 0x58442e5F81dF6Ee374B1a5a4835019EAD3968223"
    echo "  $0 rpc-node-2 rpc"
    exit 1
fi

if [ "$NODE_TYPE" = "validator" ] && [ -z "$VALIDATOR_ADDRESS" ]; then
    echo "Error: Validator address is required for validator nodes"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "========================================="
echo "Adding Node: $NODE_NAME"
echo "Type: $NODE_TYPE"
echo "========================================="
echo ""

# Get next available IP address
LAST_IP=$(docker network inspect src-chain_src-chain 2>/dev/null | \
    grep -oP '"IPv4Address": "\K172\.20\.0\.\d+' | \
    sort -t. -k4 -n | tail -1 || echo "172.20.0.12")

LAST_OCTET=$(echo $LAST_IP | cut -d. -f4)
NEXT_OCTET=$((LAST_OCTET + 1))
NODE_IP="172.20.0.$NEXT_OCTET"

echo "Node IP: $NODE_IP"

# Create data directory
NODE_DATA_DIR="$PROJECT_DIR/${NODE_NAME}-data"
if [ -d "$NODE_DATA_DIR" ]; then
    echo "⚠ Data directory already exists: $NODE_DATA_DIR"
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    mkdir -p "$NODE_DATA_DIR"
    echo "✓ Created data directory: $NODE_DATA_DIR"
fi

# Initialize node if needed
if [ ! -d "$NODE_DATA_DIR/geth" ]; then
    echo "Initializing node..."
    docker run --rm \
        -v "$NODE_DATA_DIR:/data" \
        -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
        ethereum/client-go:v1.13.5 \
        --datadir /data init /genesis.json
    echo "✓ Node initialized"
else
    echo "✓ Node already initialized"
fi

# Get validator-1 enode for bootnode
VALIDATOR1_ENODE=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
  python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@172.20.0.10:') if enode else '')" 2>/dev/null)

if [ -z "$VALIDATOR1_ENODE" ]; then
    echo "⚠ Warning: Could not get validator-1 enode. Using default."
    VALIDATOR1_ENODE="enode://e0a241e63a03f8b24bfc9179dd57521e55905a00b231fc2c6911dd5dab29f63b84c17ede2fa54432cd75e27fe1d258fcdd9886b605e024dfcbe42c6a279ca294@172.20.0.10:30303"
fi

# Determine next available ports
LAST_HTTP_PORT=$(docker ps --format "{{.Ports}}" | grep -oP '\d+:8545' | cut -d: -f1 | sort -n | tail -1 || echo "8549")
LAST_WS_PORT=$(docker ps --format "{{.Ports}}" | grep -oP '\d+:8546' | cut -d: -f1 | sort -n | tail -1 || echo "8550")
LAST_P2P_PORT=$(docker ps --format "{{.Ports}}" | grep -oP '\d+:30303' | cut -d: -f1 | sort -n | tail -1 || echo "30305")

HTTP_PORT=$((LAST_HTTP_PORT + 1))
WS_PORT=$((LAST_WS_PORT + 1))
P2P_PORT=$((LAST_P2P_PORT + 1))

echo "Ports: HTTP=$HTTP_PORT, WS=$WS_PORT, P2P=$P2P_PORT"

# Create docker-compose service entry
COMPOSE_FILE="$PROJECT_DIR/docker-compose.yml"
SERVICE_TEMPLATE=""

if [ "$NODE_TYPE" = "validator" ]; then
    SERVICE_TEMPLATE="
  # $NODE_NAME - Validator Node
  ${NODE_NAME//-/_}:
    image: ethereum/client-go:v1.13.5
    container_name: src-chain-${NODE_NAME}
    restart: unless-stopped
    command:
      - --datadir=/data
      - --networkid=2024
      - --http
      - --http.addr=0.0.0.0
      - --http.port=8545
      - --http.api=eth,net,web3,admin,miner,txpool
      - --http.corsdomain=*
      - --http.vhosts=*
      - --ws
      - --ws.addr=0.0.0.0
      - --ws.port=8546
      - --ws.api=eth,net,web3,admin,miner,txpool
      - --ws.origins=*
      - --allow-insecure-unlock
      - --mine
      - --miner.etherbase=$VALIDATOR_ADDRESS
      - --unlock=$VALIDATOR_ADDRESS
      - --password=/data/password.txt
      - --nodiscover
      - --maxpeers=50
      - --port=30303
      - --bootnodes=$VALIDATOR1_ENODE
      - --ipcdisable
    ports:
      - \"$HTTP_PORT:8545\"
      - \"$WS_PORT:8546\"
      - \"$P2P_PORT:30303\"
    volumes:
      - ./${NODE_NAME}-data:/data
      - ./config/genesis.json:/data/genesis.json:ro
      - ./config/password.txt:/data/password.txt:ro
      - ./config/static-nodes.json:/data/static-nodes.json:ro
    networks:
      src-chain:
        ipv4_address: $NODE_IP
    depends_on:
      - validator-1
    environment:
      - NODE_NAME=$NODE_NAME"
else
    SERVICE_TEMPLATE="
  # $NODE_NAME - RPC Node
  ${NODE_NAME//-/_}:
    image: ethereum/client-go:v1.13.5
    container_name: src-chain-${NODE_NAME}
    restart: unless-stopped
    command:
      - --datadir=/data
      - --networkid=2024
      - --http
      - --http.addr=0.0.0.0
      - --http.port=8545
      - --http.api=eth,net,web3,txpool
      - --http.corsdomain=*
      - --http.vhosts=*
      - --ws
      - --ws.addr=0.0.0.0
      - --ws.port=8546
      - --ws.api=eth,net,web3,txpool
      - --ws.origins=*
      - --nodiscover
      - --maxpeers=100
      - --port=30303
      - --bootnodes=$VALIDATOR1_ENODE
      - --ipcdisable
    ports:
      - \"$HTTP_PORT:8545\"
      - \"$WS_PORT:8546\"
      - \"$P2P_PORT:30303\"
    volumes:
      - ./${NODE_NAME}-data:/data
      - ./config/genesis.json:/data/genesis.json:ro
      - ./config/static-nodes.json:/data/static-nodes.json:ro
    networks:
      src-chain:
        ipv4_address: $NODE_IP
    depends_on:
      - validator-1
    environment:
      - NODE_NAME=$NODE_NAME"
fi

echo ""
echo "Add this service to docker-compose.yml:"
echo "$SERVICE_TEMPLATE"
echo ""
echo "Or run this command to append it:"
echo "cat >> docker-compose.yml << 'EOF'"
echo "$SERVICE_TEMPLATE"
echo "EOF"
echo ""

read -p "Add service to docker-compose.yml automatically? (y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Remove last line (empty) and add service before networks section
    sed -i '$ d' "$COMPOSE_FILE"
    echo "$SERVICE_TEMPLATE" >> "$COMPOSE_FILE"
    echo "" >> "$COMPOSE_FILE"
    echo "networks:" >> "$COMPOSE_FILE"
    echo "✓ Service added to docker-compose.yml"
fi

echo ""
echo "========================================="
echo "Next Steps:"
echo "========================================="
echo "1. Start the new node:"
echo "   docker-compose up -d $NODE_NAME"
echo ""
echo "2. Connect it to the network:"
echo "   ./scripts/connect-validators.sh"
echo ""
echo "3. Verify it's syncing:"
echo "   curl -X POST http://localhost:$HTTP_PORT \\"
echo "     -H 'Content-Type: application/json' \\"
echo "     -d '{\"jsonrpc\":\"2.0\",\"method\":\"eth_blockNumber\",\"params\":[],\"id\":1}'"
echo ""

