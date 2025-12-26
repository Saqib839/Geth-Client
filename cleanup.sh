#!/bin/bash

# Cleanup script for SRC Chain
# This script removes all blockchain data, Docker containers, and resets the project to a clean state

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "========================================="
echo "SRC Chain Cleanup Script"
echo "========================================="
echo ""
echo -e "${YELLOW}⚠ WARNING: This will delete ALL blockchain data!${NC}"
echo "This includes:"
echo "  - All validator data directories"
echo "  - All RPC node data directories"
echo "  - All Docker containers and networks"
echo "  - Generated docker-compose.yml"
echo ""
echo -e "${YELLOW}The following will be preserved:${NC}"
echo "  - .env file (configuration)"
echo "  - config/genesis.json (genesis configuration)"
echo "  - Scripts and source code"
echo ""

# Ask for confirmation
read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo "Starting cleanup..."

# Load environment variables to get number of validators and RPC nodes
if [ -f "$PROJECT_DIR/.env" ]; then
    source "$PROJECT_DIR/.env"
fi

NUM_VALIDATORS=${NUM_VALIDATORS:-2}
NUM_RPC_NODES=${NUM_RPC_NODES:-1}

# Step 1: Stop and remove Docker containers
echo ""
echo -e "${YELLOW}Step 1: Stopping and removing Docker containers...${NC}"
if command -v docker-compose &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
elif sudo docker-compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="sudo docker-compose"
else
    DOCKER_COMPOSE_CMD=""
fi

if [ -n "$DOCKER_COMPOSE_CMD" ] && [ -f "$PROJECT_DIR/docker-compose.yml" ]; then
    $DOCKER_COMPOSE_CMD down -v 2>/dev/null || true
    echo -e "${GREEN}✓${NC} Docker containers stopped and removed"
else
    # Fallback: remove containers manually
    sudo docker rm -f $(sudo docker ps -aq --filter "name=src-chain") 2>/dev/null || true
    sudo docker network rm src-chain_src-chain 2>/dev/null || true
    echo -e "${GREEN}✓${NC} Docker containers removed (manual cleanup)"
fi

# Step 2: Remove validator data directories
echo ""
echo -e "${YELLOW}Step 2: Removing validator data directories...${NC}"
REMOVED_VALIDATORS=0
for i in $(seq 1 20); do  # Check up to 20 validators
    VALIDATOR_DIR="$PROJECT_DIR/validator${i}-data"
    if [ -d "$VALIDATOR_DIR" ]; then
        echo "  Removing validator-${i} data..."
        sudo rm -rf "$VALIDATOR_DIR"
        REMOVED_VALIDATORS=$((REMOVED_VALIDATORS + 1))
    fi
done

# Also check for any validator directories that might exist
for dir in "$PROJECT_DIR"/validator*-data; do
    if [ -d "$dir" ]; then
        echo "  Removing $(basename $dir)..."
        sudo rm -rf "$dir"
        REMOVED_VALIDATORS=$((REMOVED_VALIDATORS + 1))
    fi
done

if [ $REMOVED_VALIDATORS -gt 0 ]; then
    echo -e "${GREEN}✓${NC} Removed $REMOVED_VALIDATORS validator data directory(ies)"
else
    echo -e "${GREEN}✓${NC} No validator data directories found"
fi

# Step 3: Remove RPC node data directories
echo ""
echo -e "${YELLOW}Step 3: Removing RPC node data directories...${NC}"
REMOVED_RPC=0

# Check for single RPC node (backward compatibility)
if [ -d "$PROJECT_DIR/rpc-node-data" ]; then
    echo "  Removing rpc-node-data..."
    sudo rm -rf "$PROJECT_DIR/rpc-node-data"
    REMOVED_RPC=$((REMOVED_RPC + 1))
fi

# Check for multiple RPC nodes
for i in $(seq 1 20); do
    RPC_DIR="$PROJECT_DIR/rpc-node${i}-data"
    if [ -d "$RPC_DIR" ]; then
        echo "  Removing rpc-node-${i}-data..."
        sudo rm -rf "$RPC_DIR"
        REMOVED_RPC=$((REMOVED_RPC + 1))
    fi
done

# Also check for any RPC directories that might exist
for dir in "$PROJECT_DIR"/rpc-node*-data; do
    if [ -d "$dir" ]; then
        echo "  Removing $(basename $dir)..."
        sudo rm -rf "$dir"
        REMOVED_RPC=$((REMOVED_RPC + 1))
    fi
done

if [ $REMOVED_RPC -gt 0 ]; then
    echo -e "${GREEN}✓${NC} Removed $REMOVED_RPC RPC node data directory(ies)"
else
    echo -e "${GREEN}✓${NC} No RPC node data directories found"
fi

# Step 4: Remove generated files
echo ""
echo -e "${YELLOW}Step 4: Removing generated files...${NC}"

# Remove docker-compose.yml (will be regenerated)
if [ -f "$PROJECT_DIR/docker-compose.yml" ]; then
    rm -f "$PROJECT_DIR/docker-compose.yml"
    echo -e "${GREEN}✓${NC} Removed docker-compose.yml"
fi

# Remove password.txt from config (will be recreated)
if [ -f "$PROJECT_DIR/config/password.txt" ]; then
    rm -f "$PROJECT_DIR/config/password.txt"
    echo -e "${GREEN}✓${NC} Removed config/password.txt"
fi

# Step 5: Clean up any orphaned Docker resources
echo ""
echo -e "${YELLOW}Step 5: Cleaning up Docker resources...${NC}"

# Remove any orphaned containers
ORPHANED=$(sudo docker ps -aq --filter "name=src-chain" 2>/dev/null | wc -l)
if [ "$ORPHANED" -gt 0 ]; then
    sudo docker rm -f $(sudo docker ps -aq --filter "name=src-chain") 2>/dev/null || true
    echo -e "${GREEN}✓${NC} Removed $ORPHANED orphaned container(s)"
fi

# Remove any orphaned networks
ORPHANED_NETWORKS=$(sudo docker network ls --filter "name=src-chain" -q 2>/dev/null | wc -l)
if [ "$ORPHANED_NETWORKS" -gt 0 ]; then
    sudo docker network rm $(sudo docker network ls --filter "name=src-chain" -q) 2>/dev/null || true
    echo -e "${GREEN}✓${NC} Removed $ORPHANED_NETWORKS orphaned network(s)"
fi

# Step 6: Clean up any backup files
echo ""
echo -e "${YELLOW}Step 6: Removing backup files...${NC}"
BACKUP_FILES=$(find "$PROJECT_DIR" -maxdepth 1 -name "docker-compose.yml.backup.*" 2>/dev/null | wc -l)
if [ "$BACKUP_FILES" -gt 0 ]; then
    rm -f "$PROJECT_DIR"/docker-compose.yml.backup.*
    echo -e "${GREEN}✓${NC} Removed $BACKUP_FILES backup file(s)"
else
    echo -e "${GREEN}✓${NC} No backup files found"
fi

# Summary
echo ""
echo -e "${GREEN}=========================================${NC}"
echo -e "${GREEN}Cleanup Complete!${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "Removed:"
echo "  - $REMOVED_VALIDATORS validator data directory(ies)"
echo "  - $REMOVED_RPC RPC node data directory(ies)"
echo "  - Docker containers and networks"
echo "  - Generated files"
echo ""
echo -e "${YELLOW}Preserved:${NC}"
echo "  - .env file (your configuration)"
echo "  - config/genesis.json (genesis configuration)"
echo "  - All scripts and source code"
echo ""
echo "To start fresh, run:"
echo "  ./scripts/setup.sh"
echo ""

