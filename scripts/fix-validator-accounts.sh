#!/bin/bash

# Script to fix validator accounts by generating new ones and updating configuration
# This will create new accounts and update genesis.json and docker-compose.yml

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "========================================="
echo "Fixing Validator Accounts"
echo "========================================="
echo ""

PASSWORD="password123"

# Stop running containers
echo "Stopping containers..."
cd "$PROJECT_DIR"
docker-compose down 2>/dev/null || true

# Backup existing data
echo "Backing up existing validator data..."
if [ -d "$PROJECT_DIR/validator1-data" ]; then
    mv "$PROJECT_DIR/validator1-data" "$PROJECT_DIR/validator1-data.backup.$(date +%s)" 2>/dev/null || true
fi
if [ -d "$PROJECT_DIR/validator2-data" ]; then
    mv "$PROJECT_DIR/validator2-data" "$PROJECT_DIR/validator2-data.backup.$(date +%s)" 2>/dev/null || true
fi

# Create directories
mkdir -p "$PROJECT_DIR/validator1-data"
mkdir -p "$PROJECT_DIR/validator2-data"
echo "$PASSWORD" > "$PROJECT_DIR/config/password.txt"

# Initialize blockchain data
echo "Initializing blockchain data..."
docker run --rm \
    -v "$PROJECT_DIR/validator1-data:/data" \
    -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
    ethereum/client-go:v1.13.5 \
    --datadir /data init /genesis.json > /dev/null 2>&1

docker run --rm \
    -v "$PROJECT_DIR/validator2-data:/data" \
    -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
    ethereum/client-go:v1.13.5 \
    --datadir /data init /genesis.json > /dev/null 2>&1

# Create new accounts
echo "Creating validator 1 account..."
VALIDATOR1_OUTPUT=$(echo "$PASSWORD" | docker run --rm -i \
    -v "$PROJECT_DIR/validator1-data:/data" \
    ethereum/client-go:v1.13.5 \
    account new --datadir /data --password /dev/stdin 2>&1)

VALIDATOR1_ADDRESS=$(echo "$VALIDATOR1_OUTPUT" | grep -oP '0x[a-fA-F0-9]{40}' | head -1)
echo "  Validator 1 address: $VALIDATOR1_ADDRESS"

echo "Creating validator 2 account..."
VALIDATOR2_OUTPUT=$(echo "$PASSWORD" | docker run --rm -i \
    -v "$PROJECT_DIR/validator2-data:/data" \
    ethereum/client-go:v1.13.5 \
    account new --datadir /data --password /dev/stdin 2>&1)

VALIDATOR2_ADDRESS=$(echo "$VALIDATOR2_OUTPUT" | grep -oP '0x[a-fA-F0-9]{40}' | head -1)
echo "  Validator 2 address: $VALIDATOR2_ADDRESS"

if [ -z "$VALIDATOR1_ADDRESS" ] || [ -z "$VALIDATOR2_ADDRESS" ]; then
    echo "Error: Failed to extract validator addresses"
    exit 1
fi

echo ""
echo "New validator addresses:"
echo "  Validator 1: $VALIDATOR1_ADDRESS"
echo "  Validator 2: $VALIDATOR2_ADDRESS"
echo ""
echo "Now updating configuration files..."

# Update genesis.json extraData field with new addresses
# The extraData format for Clique is: 32 bytes of zeros + signers (20 bytes each) + 65 bytes of zeros
# Remove '0x' prefix and convert to proper format
VALIDATOR1_HEX=$(echo "$VALIDATOR1_ADDRESS" | cut -c 3-)
VALIDATOR2_HEX=$(echo "$VALIDATOR2_ADDRESS" | cut -c 3-)

# Create extraData: 32 bytes zeros + validator1 (20 bytes) + validator2 (20 bytes) + 65 bytes zeros
EXTRA_DATA="0x$(printf '%0*d' 64 0)${VALIDATOR1_HEX}${VALIDATOR2_HEX}$(printf '%0*d' 130 0)"

# Use Node.js to update genesis.json properly
node <<EOF
const fs = require('fs');
const path = require('path');

const genesisPath = path.join('${PROJECT_DIR}', 'config', 'genesis.json');
const genesis = JSON.parse(fs.readFileSync(genesisPath, 'utf8'));

// Update extraData
genesis.extraData = '${EXTRA_DATA}';

// Update alloc section with new addresses (remove old validator addresses, add new ones)
const newValidator1 = '${VALIDATOR1_ADDRESS}';
const newValidator2 = '${VALIDATOR2_ADDRESS}';

// Remove old validator addresses from alloc
delete genesis.alloc['0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe'];
delete genesis.alloc['0xEBa385aF942f897266Dbd1cDCEF095D761fCb175'];

// Add new validator addresses with same balance
genesis.alloc[newValidator1] = {
    "balance": "1000000000000000000000000",
    "comment": "Validator-1 - 1,000,000 SRC for operations"
};

genesis.alloc[newValidator2] = {
    "balance": "1000000000000000000000000",
    "comment": "Validator-2 - 1,000,000 SRC for operations"
};

fs.writeFileSync(genesisPath, JSON.stringify(genesis, null, 2));
console.log('✓ Updated genesis.json');
EOF

# Update docker-compose.yml
echo "Updating docker-compose.yml..."
# Use sed to update the addresses in docker-compose.yml
sed -i "s/0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe/$VALIDATOR1_ADDRESS/g" "$PROJECT_DIR/docker-compose.yml"
sed -i "s/0xEBa385aF942f897266Dbd1cDCEF095D761fCb175/$VALIDATOR2_ADDRESS/g" "$PROJECT_DIR/docker-compose.yml"
echo "✓ Updated docker-compose.yml"

# Re-initialize with updated genesis.json
echo "Re-initializing with updated genesis.json..."
docker run --rm \
    -v "$PROJECT_DIR/validator1-data:/data" \
    -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
    ethereum/client-go:v1.13.5 \
    --datadir /data init /genesis.json > /dev/null 2>&1

docker run --rm \
    -v "$PROJECT_DIR/validator2-data:/data" \
    -v "$PROJECT_DIR/config/genesis.json:/genesis.json:ro" \
    ethereum/client-go:v1.13.5 \
    --datadir /data init /genesis.json > /dev/null 2>&1

echo ""
echo "========================================="
echo "Validator Accounts Fixed!"
echo "========================================="
echo ""
echo "New validator addresses:"
echo "  Validator 1: $VALIDATOR1_ADDRESS"
echo "  Validator 2: $VALIDATOR2_ADDRESS"
echo ""
echo "Configuration files updated:"
echo "  ✓ config/genesis.json"
echo "  ✓ docker-compose.yml"
echo ""
echo "You can now start the chain with:"
echo "  docker-compose up -d"
echo ""

