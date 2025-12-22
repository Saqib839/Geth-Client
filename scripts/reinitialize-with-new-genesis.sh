#!/bin/bash

# Script to re-initialize chain with new genesis configuration
# This will remove old blockchain data and start fresh with new genesis

set -e

echo "========================================="
echo "Re-initialize Chain with New Genesis"
echo "========================================="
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
cd "$(dirname "$0")/.."
docker-compose down

echo ""
echo -e "${YELLOW}Step 3: Removing old blockchain data...${NC}"
echo "Removing validator1-data/geth..."
rm -rf validator1-data/geth
rm -f validator1-data/geth.ipc
rm -f validator1-data/genesis.json

echo "Removing validator2-data/geth..."
rm -rf validator2-data/geth
rm -f validator2-data/geth.ipc
rm -f validator2-data/genesis.json

echo "Removing rpc-node-data/geth..."
rm -rf rpc-node-data/geth
rm -f rpc-node-data/geth.ipc
rm -f rpc-node-data/genesis.json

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
echo "  - Validator-1: 1,000,000 SRC"
echo "  - Validator-2: 1,000,000 SRC"
echo ""
echo "Next steps:"
echo "  1. Verify treasury balance:"
echo "     curl -X POST http://localhost:8545 -H 'Content-Type: application/json' -d '{\"jsonrpc\":\"2.0\",\"method\":\"eth_getBalance\",\"params\":[\"$TREASURY_ADDRESS\",\"latest\"],\"id\":1}'"
echo ""
echo "  2. Deploy bridge contract:"
echo "     TREASURY_ADDRESS=$TREASURY_ADDRESS npm run deploy"
echo ""

