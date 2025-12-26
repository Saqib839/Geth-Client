#!/bin/bash

# Script to re-initialize chain with new genesis configuration
# This will remove old blockchain data and start fresh with new genesis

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

echo "========================================="
echo "Re-initialize Chain with New Genesis"
echo "========================================="
echo ""
echo "Configuration:"
echo "  Validators: ${NUM_VALIDATORS}"
echo "  RPC Nodes: ${NUM_RPC_NODES}"
echo ""
echo "⚠️  WARNING: This will DELETE all existing blockchain data!"
echo "   All transactions, blocks, and state will be lost."
echo ""
read -p "Are you sure you want to continue? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Cancelled."
    exit 0
fi

# Check if treasury address is set
if [ -z "$TREASURY_ADDRESS" ]; then
    echo ""
    echo "⚠️  TREASURY_ADDRESS not set!"
    echo ""
    echo "Please set your treasury wallet address first:"
    echo "  export TREASURY_ADDRESS=0xYourTreasuryWalletAddress"
    echo "  npm run set-treasury"
    echo ""
    echo "Or run this script with:"
    echo "  TREASURY_ADDRESS=0x... ./scripts/reinitialize-with-new-genesis.sh"
    exit 1
fi

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
echo -e "${YELLOW}Step 1: Setting treasury address in genesis...${NC}"
export TREASURY_ADDRESS
node scripts/set-treasury-address.js

echo ""
echo -e "${YELLOW}Step 2: Stopping chain...${NC}"
cd "$PROJECT_DIR"
docker-compose down

echo ""
echo -e "${YELLOW}Step 3: Removing old blockchain data...${NC}"

# Remove validator data
for i in $(seq 1 $NUM_VALIDATORS); do
    VALIDATOR_DIR="$PROJECT_DIR/validator${i}-data"
    if [ -d "$VALIDATOR_DIR" ]; then
        echo "Removing validator${i}-data/geth..."
        rm -rf "$VALIDATOR_DIR/geth"
        rm -f "$VALIDATOR_DIR/geth.ipc"
        rm -f "$VALIDATOR_DIR/genesis.json"
    fi
done

# Remove RPC node data
if [ "$NUM_RPC_NODES" -gt 0 ]; then
    for i in $(seq 1 $NUM_RPC_NODES); do
        if [ "$NUM_RPC_NODES" -eq 1 ]; then
            RPC_DIR="$PROJECT_DIR/rpc-node-data"
        else
            RPC_DIR="$PROJECT_DIR/rpc-node${i}-data"
        fi
        
        if [ -d "$RPC_DIR" ]; then
            echo "Removing rpc-node${i}-data/geth..."
            rm -rf "$RPC_DIR/geth"
            rm -f "$RPC_DIR/geth.ipc"
            rm -f "$RPC_DIR/genesis.json"
        fi
    done
fi

echo -e "${GREEN}✓ Old data removed${NC}"

echo ""
echo -e "${YELLOW}Step 4: Re-initializing chain with new genesis...${NC}"
./scripts/setup.sh

echo ""
echo -e "${GREEN}=========================================${NC}"
echo -e "${GREEN}Re-initialization Complete!${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "The chain is now using the new genesis configuration with:"
echo "  - Treasury: $TREASURY_ADDRESS (1,000,000,000 SRC)"
for i in $(seq 1 $NUM_VALIDATORS); do
    echo "  - Validator-${i}: 1,000,000 SRC"
done
echo ""
echo "Next steps:"
echo "  1. Verify treasury balance:"
echo "     curl -X POST http://localhost:8545 -H 'Content-Type: application/json' -d '{\"jsonrpc\":\"2.0\",\"method\":\"eth_getBalance\",\"params\":[\"$TREASURY_ADDRESS\",\"latest\"],\"id\":1}'"
echo ""
echo "  2. Deploy bridge contract:"
echo "     TREASURY_ADDRESS=$TREASURY_ADDRESS npm run deploy"
echo ""

