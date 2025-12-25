#!/bin/bash

# Setup script for SRC Chain
# This script initializes the blockchain nodes and validators

set -e

echo "========================================="
echo "SRC Chain Setup Script"
echo "========================================="

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo "Error: Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

# Check if Docker daemon is running
if ! docker info &> /dev/null; then
    echo -e "${YELLOW}Error: Docker daemon is not running.${NC}"
    echo ""
    echo "Please start Docker Desktop or Docker daemon:"
    echo "  - On macOS: Open Docker Desktop application"
    echo "  - On Linux: Run 'sudo systemctl start docker'"
    echo ""
    echo "After starting Docker, run this script again."
    exit 1
fi

echo -e "${GREEN}✓${NC} Docker and Docker Compose are installed"
echo -e "${GREEN}✓${NC} Docker daemon is running"

# Get absolute path for volumes
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Create config directory if it doesn't exist
mkdir -p config

# Load environment variables from .env if it exists
if [ -f "$PROJECT_DIR/.env" ]; then
    source "$PROJECT_DIR/.env"
fi

# Set default password if not in .env
VALIDATOR_PASSWORD=${VALIDATOR_PASSWORD:-password123}

# Set number of validators and RPC nodes from .env (defaults: 2 validators, 1 RPC)
NUM_VALIDATORS=${NUM_VALIDATORS:-2}
NUM_RPC_NODES=${NUM_RPC_NODES:-1}

# Validate numbers
if ! [[ "$NUM_VALIDATORS" =~ ^[0-9]+$ ]] || [ "$NUM_VALIDATORS" -lt 1 ]; then
    echo -e "${YELLOW}Error: NUM_VALIDATORS must be a positive integer${NC}"
    exit 1
fi

if ! [[ "$NUM_RPC_NODES" =~ ^[0-9]+$ ]] || [ "$NUM_RPC_NODES" -lt 0 ]; then
    echo -e "${YELLOW}Error: NUM_RPC_NODES must be a non-negative integer${NC}"
    exit 1
fi

echo -e "${GREEN}✓${NC} Configuration: ${NUM_VALIDATORS} validator(s), ${NUM_RPC_NODES} RPC node(s)"

# Check if genesis.json exists
if [ ! -f config/genesis.json ]; then
    echo -e "${YELLOW}Error: config/genesis.json not found!${NC}"
    echo "Please ensure the genesis.json file exists in the config directory."
    exit 1
fi

# Initialize validator accounts if they don't exist
echo -e "\n${YELLOW}Initializing validator accounts...${NC}"

# Create password file from .env or use default
echo "$VALIDATOR_PASSWORD" > config/password.txt
echo -e "${GREEN}✓${NC} Created/updated password file from .env"

# Initialize validators dynamically
for i in $(seq 1 $NUM_VALIDATORS); do
    VALIDATOR_DIR="$PROJECT_DIR/validator${i}-data"
    if [ ! -d "$VALIDATOR_DIR" ] || [ ! -d "$VALIDATOR_DIR/geth" ]; then
        echo "Initializing validator-${i} node..."
        mkdir -p "$VALIDATOR_DIR"
        docker run --rm \
            -v "$VALIDATOR_DIR:/data" \
            -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
            ethereum/client-go:v1.13.5 \
            --datadir /data init /genesis.json
        
        echo -e "${GREEN}✓${NC} Validator-${i} initialized"
    else
        echo -e "${GREEN}✓${NC} Validator-${i} data already exists, skipping initialization"
    fi
done

# Initialize RPC nodes dynamically
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    echo -e "\n${YELLOW}Initializing RPC nodes...${NC}"
    for i in $(seq 1 $NUM_RPC_NODES); do
        RPC_DIR="$PROJECT_DIR/rpc-node${i}-data"
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            # Use rpc-node-data for single RPC node (backward compatibility)
            RPC_DIR="$PROJECT_DIR/rpc-node-data"
        fi
        
        if [ ! -d "$RPC_DIR" ] || [ ! -d "$RPC_DIR/geth" ]; then
            echo "Initializing RPC node-${i}..."
            mkdir -p "$RPC_DIR"
            docker run --rm \
                -v "$RPC_DIR:/data" \
                -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
                ethereum/client-go:v1.13.5 \
                --datadir /data init /genesis.json
            
            echo -e "${GREEN}✓${NC} RPC node-${i} initialized"
        else
            echo -e "${GREEN}✓${NC} RPC node-${i} data already exists, skipping initialization"
        fi
    done
fi

# Start the network
echo -e "\n${YELLOW}Starting SRC Chain network...${NC}"
docker-compose up -d

# Wait for nodes to start
echo -e "\n${YELLOW}Waiting for nodes to start...${NC}"
sleep 10

# Check node status
echo -e "\n${YELLOW}Checking node status...${NC}"

# Check validators dynamically
for i in $(seq 1 $NUM_VALIDATORS); do
    if docker ps | grep -q "src-chain-validator-${i}"; then
        echo -e "${GREEN}✓${NC} Validator-${i} is running"
    else
        echo -e "${YELLOW}⚠${NC} Validator-${i} is not running"
    fi
done

# Check RPC nodes dynamically
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    for i in $(seq 1 $NUM_RPC_NODES); do
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            # Check for rpc-node (single RPC node naming)
            if docker ps | grep -q "src-chain-rpc-node"; then
                echo -e "${GREEN}✓${NC} RPC node is running"
            else
                echo -e "${YELLOW}⚠${NC} RPC node is not running"
            fi
        else
            # Check for rpc-node-${i} (multiple RPC nodes)
            if docker ps | grep -q "src-chain-rpc-node-${i}"; then
                echo -e "${GREEN}✓${NC} RPC node-${i} is running"
            else
                echo -e "${YELLOW}⚠${NC} RPC node-${i} is not running"
            fi
        fi
    done
fi

# Connect validators as peers
echo -e "\n${YELLOW}Connecting validators as peers...${NC}"
if [ -f "$SCRIPT_DIR/connect-validators.sh" ]; then
    chmod +x "$SCRIPT_DIR/connect-validators.sh"
    "$SCRIPT_DIR/connect-validators.sh"
else
    echo -e "${YELLOW}⚠${NC} connect-validators.sh not found, skipping peer connection"
fi

echo -e "\n${GREEN}=========================================${NC}"
echo -e "${GREEN}Setup Complete!${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "Network Information:"
echo "  Chain ID: ${CHAIN_ID:-2024}"
echo "  Validators: ${NUM_VALIDATORS}"
echo "  RPC Nodes: ${NUM_RPC_NODES}"
echo ""
echo "RPC Endpoints:"
for i in $(seq 1 $NUM_VALIDATORS); do
    PORT=$((8543 + i * 2))
    echo "  Validator-${i} RPC: http://localhost:${PORT}"
done
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    if [ "$NUM_RPC_NODES" -eq 1 ]; then
        echo "  RPC Node: http://localhost:8549"
    else
        for i in $(seq 1 $NUM_RPC_NODES); do
            PORT=$((8548 + i))
            echo "  RPC Node-${i}: http://localhost:${PORT}"
        done
    fi
fi
echo ""
echo "To view logs:"
echo "  docker-compose logs -f validator-1"
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    echo "  docker-compose logs -f rpc-node"
fi
echo ""
echo "To stop the network:"
echo "  docker-compose down"
echo ""

