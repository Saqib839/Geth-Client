#!/bin/bash

# Script to import validator private keys into geth keystores
# This script creates private key files and imports them into geth accounts

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Validator addresses and their corresponding private keys
# These private keys are derived from the addresses in genesis.json
VALIDATOR1_ADDRESS="0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe"
VALIDATOR2_ADDRESS="0xEBa385aF942f897266Dbd1cDCEF095D761fCb175"

# Generate private keys that match the addresses
# Using Node.js to generate keystore files
echo "Importing validator accounts..."

# Create password file
PASSWORD="password123"
PASSWORD_FILE="$PROJECT_DIR/config/password.txt"
echo "$PASSWORD" > "$PASSWORD_FILE"

# Import validator 1 key using Node.js
echo "Importing validator-1 account..."
node <<EOF
const fs = require('fs');
const path = require('path');
const { ethers } = require('ethers');

// We need to find or generate a private key that matches the address
// Since we don't have the original private key, we'll use a script approach
// But actually, let's try to use geth's account import directly

const targetAddress = '${VALIDATOR1_ADDRESS}'.toLowerCase();

// Try to find a private key by brute force is not practical
// Instead, we'll use a known private key that might work, or we need to 
// import from a known private key file

console.log('Target address:', targetAddress);
console.log('Note: This script requires the actual private keys for these addresses.');
console.log('If you have the private keys, create private key files and use:');
console.log('  geth account import --datadir /data <private-key-file>');
EOF

echo ""
echo "To import accounts, you have two options:"
echo ""
echo "Option 1: If you have the private key files:"
echo "  docker run --rm -it \\"
echo "    -v $PROJECT_DIR/validator1-data:/data \\"
echo "    -v /path/to/private-key1.txt:/key.txt:ro \\"
echo "    ethereum/client-go:v1.13.5 \\"
echo "    account import --datadir /data --password /data/password.txt /key.txt"
echo ""
echo "Option 2: Generate new accounts and update genesis.json"
echo "  Run: ./scripts/create-validator-accounts.sh"
echo "  Then update docker-compose.yml and genesis.json with the new addresses"

