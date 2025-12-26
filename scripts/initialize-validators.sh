#!/bin/bash

# Script to initialize validator accounts for a new blockchain
# This generates accounts, updates genesis.json, and prepares .env file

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
VALIDATOR_PASSWORD=${VALIDATOR_PASSWORD:-password123}
CHAIN_ID=${CHAIN_ID:-2024}

echo "========================================="
echo "Initializing Validator Accounts"
echo "========================================="
echo "Configuration:"
echo "  Validators: ${NUM_VALIDATORS}"
echo "  RPC Nodes: ${NUM_RPC_NODES}"
echo "  Chain ID: ${CHAIN_ID}"
echo ""

# Check if validator data already exists
EXISTING_VALIDATORS=0
for i in $(seq 1 $NUM_VALIDATORS); do
    if [ -d "$PROJECT_DIR/validator${i}-data/keystore" ] && [ -n "$(ls -A "$PROJECT_DIR/validator${i}-data/keystore" 2>/dev/null)" ]; then
        EXISTING_VALIDATORS=$((EXISTING_VALIDATORS + 1))
    fi
done

if [ $EXISTING_VALIDATORS -gt 0 ] && [ $EXISTING_VALIDATORS -lt $NUM_VALIDATORS ]; then
    echo "⚠ Warning: Found ${EXISTING_VALIDATORS} existing validator(s), but ${NUM_VALIDATORS} configured."
    echo "  This may cause issues. Consider removing old validator data or adjusting NUM_VALIDATORS."
    read -p "Continue anyway? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        exit 0
    fi
fi

# Determine docker command (check if sudo is needed)
if docker info &>/dev/null; then
    DOCKER_CMD="docker"
elif sudo docker info &>/dev/null; then
    DOCKER_CMD="sudo docker"
else
    echo "✗ Error: Cannot access Docker. Please ensure Docker is installed and running."
    echo "  Try: sudo systemctl start docker"
    exit 1
fi

# Generate validator accounts
echo "Generating validator accounts..."
declare -a VALIDATOR_ADDRESSES

for i in $(seq 1 $NUM_VALIDATORS); do
    VALIDATOR_DIR="$PROJECT_DIR/validator${i}-data"
    mkdir -p "$VALIDATOR_DIR"
    
    # Check if account already exists
    if [ -d "$VALIDATOR_DIR/keystore" ] && [ -n "$(ls -A "$VALIDATOR_DIR/keystore" 2>/dev/null)" ]; then
        echo "  Validator-${i}: Account already exists, extracting address..."
        # Extract address from existing keystore
        KEYSTORE_FILE=$(ls "$VALIDATOR_DIR/keystore" | head -1)
        ADDRESS=$(echo "$KEYSTORE_FILE" | grep -oP '--\K[a-fA-F0-9]{40}' || echo "")
        if [ -n "$ADDRESS" ]; then
            VALIDATOR_ADDRESSES[$i]="0x${ADDRESS}"
            echo "    Address: ${VALIDATOR_ADDRESSES[$i]}"
        else
            echo "    ⚠ Could not extract address from keystore, creating new account..."
            # Create new account
            OUTPUT=$(echo "$VALIDATOR_PASSWORD" | $DOCKER_CMD run --rm -i \
                -v "$VALIDATOR_DIR:/data" \
                ethereum/client-go:v1.13.5 \
                account new --datadir /data --password /dev/stdin 2>&1)
            ADDRESS=$(echo "$OUTPUT" | grep -oP '0x[a-fA-F0-9]{40}' | head -1)
            if [ -z "$ADDRESS" ]; then
                echo "    ✗ Failed to create account. Output: $OUTPUT"
                exit 1
            fi
            VALIDATOR_ADDRESSES[$i]=$ADDRESS
            echo "    New Address: $ADDRESS"
        fi
    else
        echo "  Validator-${i}: Creating new account..."
        OUTPUT=$(echo "$VALIDATOR_PASSWORD" | $DOCKER_CMD run --rm -i \
            -v "$VALIDATOR_DIR:/data" \
            ethereum/client-go:v1.13.5 \
            account new --datadir /data --password /dev/stdin 2>&1)
        ADDRESS=$(echo "$OUTPUT" | grep -oP '0x[a-fA-F0-9]{40}' | head -1)
        
        if [ -z "$ADDRESS" ]; then
            echo "✗ Failed to create validator-${i} account"
            echo "  Docker output: $OUTPUT"
            echo "  Check if Docker is running: $DOCKER_CMD ps"
            exit 1
        fi
        
        VALIDATOR_ADDRESSES[$i]=$ADDRESS
        echo "    Address: $ADDRESS"
        
        # Fix permissions so keystore files are accessible from host
        if [ -d "$VALIDATOR_DIR/keystore" ]; then
            sudo chown -R $(id -u):$(id -g) "$VALIDATOR_DIR/keystore" 2>/dev/null || true
            sudo chmod -R 755 "$VALIDATOR_DIR/keystore" 2>/dev/null || true
        fi
    fi
done

echo ""
echo "Validator Addresses:"
for i in $(seq 1 $NUM_VALIDATORS); do
    echo "  VALIDATOR${i}_ADDRESS=${VALIDATOR_ADDRESSES[$i]}"
done

# Update .env file with validator addresses
echo ""
echo "Updating .env file..."
ENV_FILE="$PROJECT_DIR/.env"
if [ ! -f "$ENV_FILE" ]; then
    if [ -f "$PROJECT_DIR/.env.example" ]; then
        cp "$PROJECT_DIR/.env.example" "$ENV_FILE"
    else
        touch "$ENV_FILE"
    fi
fi

# Update or add validator addresses in .env
for i in $(seq 1 $NUM_VALIDATORS); do
    VAR_NAME="VALIDATOR${i}_ADDRESS"
    ADDRESS="${VALIDATOR_ADDRESSES[$i]}"
    
    if grep -q "^${VAR_NAME}=" "$ENV_FILE" 2>/dev/null; then
        # Update existing
        if [[ "$OSTYPE" == "darwin"* ]]; then
            # macOS
            sed -i '' "s|^${VAR_NAME}=.*|${VAR_NAME}=${ADDRESS}|" "$ENV_FILE"
        else
            # Linux
            sed -i "s|^${VAR_NAME}=.*|${VAR_NAME}=${ADDRESS}|" "$ENV_FILE"
        fi
    else
        # Add new
        echo "${VAR_NAME}=${ADDRESS}" >> "$ENV_FILE"
    fi
done

# Also ensure NUM_VALIDATORS is set
if ! grep -q "^NUM_VALIDATORS=" "$ENV_FILE" 2>/dev/null; then
    echo "NUM_VALIDATORS=${NUM_VALIDATORS}" >> "$ENV_FILE"
fi

if ! grep -q "^NUM_RPC_NODES=" "$ENV_FILE" 2>/dev/null; then
    echo "NUM_RPC_NODES=${NUM_RPC_NODES}" >> "$ENV_FILE"
fi

if ! grep -q "^VALIDATOR_PASSWORD=" "$ENV_FILE" 2>/dev/null; then
    echo "VALIDATOR_PASSWORD=${VALIDATOR_PASSWORD}" >> "$ENV_FILE"
fi

echo "✓ .env file updated"

# Update genesis.json with validator addresses
echo ""
echo "Updating genesis.json..."

# Ensure config directory exists
mkdir -p "$PROJECT_DIR/config"

# Build validator addresses array for Node.js
VALIDATOR_ADDRS_JSON="["
for i in $(seq 1 $NUM_VALIDATORS); do
    if [ $i -gt 1 ]; then
        VALIDATOR_ADDRS_JSON+=","
    fi
    VALIDATOR_ADDRS_JSON+="\"${VALIDATOR_ADDRESSES[$i]}\""
done
VALIDATOR_ADDRS_JSON+="]"

# Get treasury address from .env if set
TREASURY_ADDRESS=${TREASURY_ADDRESS:-"0x0000000000000000000000000000000000000000"}

node <<EOF
const fs = require('fs');
const path = require('path');

const genesisPath = path.join('${PROJECT_DIR}', 'config', 'genesis.json');
let genesis;

// Create genesis.json if it doesn't exist
if (!fs.existsSync(genesisPath)) {
    console.log('Creating new genesis.json template...');
    genesis = {
        "config": {
            "chainId": ${CHAIN_ID},
            "homesteadBlock": 0,
            "eip150Block": 0,
            "eip155Block": 0,
            "eip158Block": 0,
            "byzantiumBlock": 0,
            "constantinopleBlock": 0,
            "petersburgBlock": 0,
            "istanbulBlock": 0,
            "berlinBlock": 0,
            "londonBlock": 0,
            "clique": {
                "period": 5,
                "epoch": 30000
            }
        },
        "difficulty": "0x1",
        "gasLimit": "0x8000000",
        "extraData": "0x",
        "alloc": {},
        "_comment": {
            "token": {
                "name": "SRC",
                "symbol": "SRC",
                "decimals": 18,
                "totalSupply": "1000000000000000000000000000",
                "description": "Native SRC token configured in genesis. Token name and symbol should be set via client configuration."
            },
            "allocation": {
                "treasury": "1,000,000,000 SRC (1 billion) - 100% of total supply",
                "note": "Replace TREASURY_WALLET_ADDRESS_PLACEHOLDER with actual treasury wallet address"
            }
        }
    };
} else {
    genesis = JSON.parse(fs.readFileSync(genesisPath, 'utf8'));
    // Ensure _comment section exists
    if (!genesis._comment) {
        genesis._comment = {
            "token": {
                "name": "SRC",
                "symbol": "SRC",
                "decimals": 18,
                "totalSupply": "1000000000000000000000000000",
                "description": "Native SRC token configured in genesis. Token name and symbol should be set via client configuration."
            },
            "allocation": {
                "treasury": "1,000,000,000 SRC (1 billion) - 100% of total supply",
                "note": "Replace TREASURY_WALLET_ADDRESS_PLACEHOLDER with actual treasury wallet address"
            }
        };
    }
}

// Get validator addresses from environment
const validatorAddresses = ${VALIDATOR_ADDRS_JSON};
const treasuryAddress = '${TREASURY_ADDRESS}';

// Remove all existing validator allocations (keep treasury)
const treasuryAddresses = Object.keys(genesis.alloc || {}).filter(addr => 
    genesis.alloc[addr].comment && genesis.alloc[addr].comment.includes('Treasury')
);

const newAlloc = {};
// Keep treasury addresses
treasuryAddresses.forEach(addr => {
    newAlloc[addr] = genesis.alloc[addr];
});

// Add treasury if not exists and address is valid
if (treasuryAddress && treasuryAddress !== '0x0000000000000000000000000000000000000000' && !newAlloc[treasuryAddress]) {
    newAlloc[treasuryAddress] = {
        "balance": "1000000000000000000000000000",
        "comment": "Company Treasury - 1,000,000,000 SRC (1 billion) - Total Supply"
    };
}

// Add new validator addresses
validatorAddresses.forEach((addr, idx) => {
    newAlloc[addr] = {
        "balance": "0",
        "comment": \`Validator-\${idx + 1} - 0 SRC for operations\`
    };
});

genesis.alloc = newAlloc;

// Update extraData for Clique consensus
// Format: 32 bytes zeros + validator addresses (20 bytes each) + 65 bytes zeros
let extraData = '0x' + '0'.repeat(64); // 32 bytes zeros

validatorAddresses.forEach(addr => {
    extraData += addr.slice(2).toLowerCase(); // Remove 0x and add 20 bytes
});

extraData += '0'.repeat(130); // 65 bytes zeros

genesis.extraData = extraData;

fs.writeFileSync(genesisPath, JSON.stringify(genesis, null, 2));
console.log('✓ Updated genesis.json');
console.log('  - Validator addresses added to alloc');
console.log('  - extraData updated for Clique consensus');
EOF

echo ""
echo "========================================="
echo "Initialization Complete!"
echo "========================================="
echo ""
echo "Next steps:"
echo "  1. Review .env file: cat .env | grep VALIDATOR"
echo "  2. Review genesis.json: cat config/genesis.json | grep -A 2 'Validator'"
echo "  3. Run setup: ./scripts/setup.sh"
echo ""

