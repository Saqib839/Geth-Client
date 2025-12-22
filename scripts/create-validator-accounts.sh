#!/bin/bash

# Script to create validator accounts for Clique consensus

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Creating validator accounts..."

# Create validator 1 account
echo "Creating account for validator-1..."
echo "password123" | docker run --rm -i \
    -v "$PROJECT_DIR/validator1-data:/data" \
    ethereum/client-go:v1.13.5 \
    account new --datadir /data --password /dev/stdin

# Create validator 2 account  
echo "Creating account for validator-2..."
echo "password123" | docker run --rm -i \
    -v "$PROJECT_DIR/validator2-data:/data" \
    ethereum/client-go:v1.13.5 \
    account new --datadir /data --password /dev/stdin

echo "Accounts created. Note the addresses above."
echo "You'll need to update the genesis.json extraData field with the actual addresses."

