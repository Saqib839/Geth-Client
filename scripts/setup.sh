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

# Initialize validator 1
if [ ! -d "$PROJECT_DIR/validator1-data" ] || [ ! -d "$PROJECT_DIR/validator1-data/geth" ]; then
    echo "Initializing validator-1 node..."
    mkdir -p "$PROJECT_DIR/validator1-data"
    docker run --rm \
        -v "$PROJECT_DIR/validator1-data:/data" \
        -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
        ethereum/client-go:v1.13.5 \
        --datadir /data init /genesis.json
    
    echo -e "${GREEN}✓${NC} Validator-1 initialized"
else
    echo -e "${GREEN}✓${NC} Validator-1 data already exists, skipping initialization"
fi

# Initialize validator 2
if [ ! -d "$PROJECT_DIR/validator2-data" ] || [ ! -d "$PROJECT_DIR/validator2-data/geth" ]; then
    echo "Initializing validator-2 node..."
    mkdir -p "$PROJECT_DIR/validator2-data"
    docker run --rm \
        -v "$PROJECT_DIR/validator2-data:/data" \
        -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
        ethereum/client-go:v1.13.5 \
        --datadir /data init /genesis.json
    
    echo -e "${GREEN}✓${NC} Validator-2 initialized"
else
    echo -e "${GREEN}✓${NC} Validator-2 data already exists, skipping initialization"
fi

# Start the network
echo -e "\n${YELLOW}Starting SRC Chain network...${NC}"
docker-compose up -d

# Wait for nodes to start
echo -e "\n${YELLOW}Waiting for nodes to start...${NC}"
sleep 10

# Check node status
echo -e "\n${YELLOW}Checking node status...${NC}"

# Check validator-1
if docker ps | grep -q src-chain-validator-1; then
    echo -e "${GREEN}✓${NC} Validator-1 is running"
else
    echo -e "${YELLOW}⚠${NC} Validator-1 is not running"
fi

# Check validator-2
if docker ps | grep -q src-chain-validator-2; then
    echo -e "${GREEN}✓${NC} Validator-2 is running"
else
    echo -e "${YELLOW}⚠${NC} Validator-2 is not running"
fi

# Check RPC node
if docker ps | grep -q src-chain-rpc-node; then
    echo -e "${GREEN}✓${NC} RPC node is running"
else
    echo -e "${YELLOW}⚠${NC} RPC node is not running"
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
echo "  Chain ID: 2024"
echo "  Validator-1 RPC: http://localhost:8545"
echo "  Validator-2 RPC: http://localhost:8547"
echo "  RPC Node: http://localhost:8549"
echo ""
echo "To view logs:"
echo "  docker-compose logs -f validator-1"
echo ""
echo "To stop the network:"
echo "  docker-compose down"
echo ""

