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

# Determine docker command (check if sudo is needed)
if docker info &>/dev/null; then
    DOCKER_CMD="docker"
    DOCKER_COMPOSE_CMD="docker-compose"
elif sudo docker info &>/dev/null; then
    DOCKER_CMD="sudo docker"
    DOCKER_COMPOSE_CMD="sudo docker-compose"
else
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

# Check if validators have keystore files (source of truth - check this first)
MISSING_KEYSTORES=false
for i in $(seq 1 $NUM_VALIDATORS); do
    VALIDATOR_DIR="$PROJECT_DIR/validator${i}-data"
    if [ ! -d "$VALIDATOR_DIR/keystore" ] || [ -z "$(ls -A "$VALIDATOR_DIR/keystore" 2>/dev/null)" ]; then
        MISSING_KEYSTORES=true
        break
    fi
done

# Only run initialize-validators.sh once if keystores are missing
if [ "$MISSING_KEYSTORES" = true ]; then
    echo -e "${YELLOW}⚠ Validator keystore files not found${NC}"
    echo "  Running initialize-validators.sh to create accounts..."
    if [ -f "$SCRIPT_DIR/initialize-validators.sh" ]; then
        chmod +x "$SCRIPT_DIR/initialize-validators.sh"
        "$SCRIPT_DIR/initialize-validators.sh"
        # Reload .env after initialization
        if [ -f "$PROJECT_DIR/.env" ]; then
            source "$PROJECT_DIR/.env"
        fi
    else
        echo -e "${YELLOW}Error: initialize-validators.sh not found!${NC}"
        echo "  Please run: ./scripts/initialize-validators.sh"
        exit 1
    fi
fi

# Check if docker-compose.yml needs to be regenerated
if [ ! -f "$PROJECT_DIR/docker-compose.yml" ] || ! grep -q "validator-${NUM_VALIDATORS}:" "$PROJECT_DIR/docker-compose.yml" 2>/dev/null; then
    echo -e "${YELLOW}⚠ docker-compose.yml may need regeneration${NC}"
    echo "  Running generate-docker-compose.sh..."
    if [ -f "$SCRIPT_DIR/generate-docker-compose.sh" ]; then
        chmod +x "$SCRIPT_DIR/generate-docker-compose.sh"
        "$SCRIPT_DIR/generate-docker-compose.sh"
    else
        echo "  Warning: generate-docker-compose.sh not found, continuing with existing docker-compose.yml..."
    fi
fi

# Initialize validator accounts if they don't exist
echo -e "\n${YELLOW}Initializing blockchain data...${NC}"

# Create password file from .env or use default
echo "$VALIDATOR_PASSWORD" > config/password.txt
echo -e "${GREEN}✓${NC} Created/updated password file from .env"

# Initialize validators dynamically
# Check if genesis.json is newer than geth data (indicates genesis was updated)
GENESIS_TIME=$(stat -c %Y "$PROJECT_DIR/config/genesis.json" 2>/dev/null || echo "0")

for i in $(seq 1 $NUM_VALIDATORS); do
    VALIDATOR_DIR="$PROJECT_DIR/validator${i}-data"
    GETH_DIR="$VALIDATOR_DIR/geth"
    
    # Check if re-initialization is needed
    NEEDS_INIT=false
    if [ ! -d "$VALIDATOR_DIR" ] || [ ! -d "$GETH_DIR" ]; then
        NEEDS_INIT=true
    elif [ -d "$GETH_DIR" ]; then
        # Check if genesis.json is newer than geth data
        GETH_TIME=$(stat -c %Y "$GETH_DIR" 2>/dev/null || echo "0")
        if [ "$GENESIS_TIME" -gt "$GETH_TIME" ]; then
            echo -e "${YELLOW}⚠${NC} Genesis.json is newer than validator-${i} data, re-initializing..."
            sudo rm -rf "$GETH_DIR"
            NEEDS_INIT=true
        fi
    fi
    
    if [ "$NEEDS_INIT" = true ]; then
        echo "Initializing validator-${i} node..."
        mkdir -p "$VALIDATOR_DIR"
        $DOCKER_CMD run --rm \
            -v "$VALIDATOR_DIR:/data" \
            -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
            ethereum/client-go:v1.13.5 \
            --datadir /data init /genesis.json
        
        # Fix permissions so data is accessible from host
        sudo chown -R $(id -u):$(id -g) "$VALIDATOR_DIR" 2>/dev/null || true
        sudo chmod -R 755 "$VALIDATOR_DIR" 2>/dev/null || true
        
        echo -e "${GREEN}✓${NC} Validator-${i} initialized"
    else
        echo -e "${GREEN}✓${NC} Validator-${i} data already exists and up to date"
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
        
        GETH_DIR="$RPC_DIR/geth"
        
        # Check if re-initialization is needed
        NEEDS_INIT=false
        if [ ! -d "$RPC_DIR" ] || [ ! -d "$GETH_DIR" ]; then
            NEEDS_INIT=true
        elif [ -d "$GETH_DIR" ]; then
            # Check if genesis.json is newer than geth data
            GETH_TIME=$(stat -c %Y "$GETH_DIR" 2>/dev/null || echo "0")
            if [ "$GENESIS_TIME" -gt "$GETH_TIME" ]; then
                echo -e "${YELLOW}⚠${NC} Genesis.json is newer than RPC node-${i} data, re-initializing..."
                sudo rm -rf "$GETH_DIR"
                NEEDS_INIT=true
            fi
        fi
        
        if [ "$NEEDS_INIT" = true ]; then
            echo "Initializing RPC node-${i}..."
            mkdir -p "$RPC_DIR"
            $DOCKER_CMD run --rm \
                -v "$RPC_DIR:/data" \
                -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
                ethereum/client-go:v1.13.5 \
                --datadir /data init /genesis.json
            
            # Fix permissions so data is accessible from host
            sudo chown -R $(id -u):$(id -g) "$RPC_DIR" 2>/dev/null || true
            sudo chmod -R 755 "$RPC_DIR" 2>/dev/null || true
            
            echo -e "${GREEN}✓${NC} RPC node-${i} initialized"
        else
            echo -e "${GREEN}✓${NC} RPC node-${i} data already exists and up to date"
        fi
    done
fi

# Start the network
echo -e "\n${YELLOW}Starting SRC Chain network...${NC}"
$DOCKER_COMPOSE_CMD up -d

# Wait for nodes to start
echo -e "\n${YELLOW}Waiting for nodes to start...${NC}"
sleep 10

# Check node status
echo -e "\n${YELLOW}Checking node status...${NC}"

# Check validators dynamically
for i in $(seq 1 $NUM_VALIDATORS); do
    if $DOCKER_CMD ps | grep -q "src-chain-validator-${i}"; then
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
            if $DOCKER_CMD ps | grep -q "src-chain-rpc-node"; then
                echo -e "${GREEN}✓${NC} RPC node is running"
            else
                echo -e "${YELLOW}⚠${NC} RPC node is not running"
            fi
        else
            # Check for rpc-node-${i} (multiple RPC nodes)
            if $DOCKER_CMD ps | grep -q "src-chain-rpc-node-${i}"; then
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
# RPC node-1 always uses fixed port 8545
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    if [ "$NUM_RPC_NODES" -eq 1 ]; then
        echo "  RPC Node: http://localhost:8545"
    else
        for i in $(seq 1 $NUM_RPC_NODES); do
            if [ "$i" -eq 1 ]; then
                echo "  RPC Node-${i}: http://localhost:8545"
            else
                # Last validator WS port: 8548 + (NUM_VALIDATORS-1)*2
                # RPC node-i HTTP: last_validator_ws + 1 + (i-2)*2
                LAST_VALIDATOR_WS=$((8548 + (NUM_VALIDATORS - 1) * 2))
                PORT=$((LAST_VALIDATOR_WS + 1 + (i - 2) * 2))
                echo "  RPC Node-${i}: http://localhost:${PORT}"
            fi
        done
    fi
fi
# Validators start from port 8547
for i in $(seq 1 $NUM_VALIDATORS); do
    PORT=$((8547 + (i - 1) * 2))
    echo "  Validator-${i} RPC: http://localhost:${PORT}"
done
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

