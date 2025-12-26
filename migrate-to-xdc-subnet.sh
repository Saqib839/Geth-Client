#!/bin/bash

# Complete Migration to XDC Subnet
# This script removes all Geth-based setup and prepares for XDC Subnet

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "========================================="
echo "Complete Migration to XDC Subnet"
echo "========================================="
echo ""
echo -e "${YELLOW}⚠ WARNING: This will DELETE all Geth-based blockchain data!${NC}"
echo ""
echo "This will remove:"
echo "  - All Docker containers and networks (Geth-based)"
echo "  - All validator data directories"
echo "  - All RPC node data directories"
echo "  - docker-compose.yml (Geth configuration)"
echo "  - config/genesis.json (Geth genesis)"
echo "  - Geth-related scripts"
echo "  - Geth-related documentation"
echo ""
echo -e "${GREEN}This will preserve:${NC}"
echo "  - XDC Subnet files (start_xdc.sh, generated/)"
echo "  - Contracts directory"
echo "  - .env file (you may want to update it)"
echo "  - package.json and node_modules"
echo ""

read -p "Are you sure you want to proceed? Type 'yes' to confirm: " confirm
if [ "$confirm" != "yes" ]; then
    echo -e "${GREEN}Migration cancelled.${NC}"
    exit 0
fi

echo ""
echo -e "${BLUE}Step 1: Stopping and removing Docker containers...${NC}"
sudo docker-compose down -v --remove-orphans 2>/dev/null || true
echo -e "${GREEN}✓${NC} Docker containers stopped"

echo ""
echo -e "${BLUE}Step 2: Removing Geth network...${NC}"
sudo docker network rm src-chain_src-chain 2>/dev/null || true
echo -e "${GREEN}✓${NC} Geth network removed"

echo ""
echo -e "${BLUE}Step 3: Removing validator data directories...${NC}"
for dir in "$PROJECT_DIR"/validator*-data; do
    if [ -d "$dir" ]; then
        sudo rm -rf "$dir"
        echo -e "${GREEN}✓${NC} Removed $(basename "$dir")"
    fi
done

echo ""
echo -e "${BLUE}Step 4: Removing RPC node data directories...${NC}"
for dir in "$PROJECT_DIR"/rpc-node*-data; do
    if [ -d "$dir" ]; then
        sudo rm -rf "$dir"
        echo -e "${GREEN}✓${NC} Removed $(basename "$dir")"
    fi
done
# Also remove old single rpc-node-data if it exists
if [ -d "$PROJECT_DIR/rpc-node-data" ]; then
    sudo rm -rf "$PROJECT_DIR/rpc-node-data"
    echo -e "${GREEN}✓${NC} Removed rpc-node-data"
fi

echo ""
echo -e "${BLUE}Step 5: Removing Geth configuration files...${NC}"
if [ -f "$PROJECT_DIR/docker-compose.yml" ]; then
    sudo rm "$PROJECT_DIR/docker-compose.yml"
    echo -e "${GREEN}✓${NC} Removed docker-compose.yml"
fi

if [ -f "$PROJECT_DIR/config/genesis.json" ]; then
    sudo rm "$PROJECT_DIR/config/genesis.json"
    echo -e "${GREEN}✓${NC} Removed config/genesis.json"
fi

if [ -f "$PROJECT_DIR/config/password.txt" ]; then
    sudo rm "$PROJECT_DIR/config/password.txt"
    echo -e "${GREEN}✓${NC} Removed config/password.txt"
fi

echo ""
echo -e "${BLUE}Step 6: Removing Geth-related scripts...${NC}"
GETH_SCRIPTS=(
    "scripts/setup.sh"
    "scripts/connect-validators.sh"
    "scripts/generate-docker-compose.sh"
    "scripts/initialize-validators.sh"
    "scripts/generate-validator-accounts.js"
    "scripts/get-validator-key.js"
    "scripts/reinitialize-with-new-genesis.sh"
    "scripts/test-chain.js"
    "scripts/set-treasury-address.js"
    "scripts/transfer-from-treasury.js"
    "scripts/check-balance.js"
    "scripts/deploy-contracts.js"
    "scripts/test-bridge.js"
)

for script in "${GETH_SCRIPTS[@]}"; do
    if [ -f "$PROJECT_DIR/$script" ]; then
        sudo rm "$PROJECT_DIR/$script"
        echo -e "${GREEN}✓${NC} Removed $script"
    fi
done

echo ""
echo -e "${BLUE}Step 7: Removing Geth-related documentation...${NC}"
GETH_DOCS=(
    "README.md"
    "QUICK_START.md"
    "SETUP_GUIDE.md"
    "WORKFLOW.md"
    "COMMANDS.md"
    "XDC_SUBNET_MIGRATION.md"
)

for doc in "${GETH_DOCS[@]}"; do
    if [ -f "$PROJECT_DIR/$doc" ]; then
        sudo rm "$PROJECT_DIR/$doc"
        echo -e "${GREEN}✓${NC} Removed $doc"
    fi
done

echo ""
echo -e "${BLUE}Step 8: Removing cleanup script (Geth-specific)...${NC}"
if [ -f "$PROJECT_DIR/cleanup.sh" ]; then
    sudo rm "$PROJECT_DIR/cleanup.sh"
    echo -e "${GREEN}✓${NC} Removed cleanup.sh"
fi

echo ""
echo -e "${BLUE}Step 9: Cleaning up backup files...${NC}"
find "$PROJECT_DIR" -type f -name "*.backup" -delete 2>/dev/null || true
find "$PROJECT_DIR" -type f -name "docker-compose.yml.backup.*" -delete 2>/dev/null || true
echo -e "${GREEN}✓${NC} Backup files removed"

echo ""
echo -e "${BLUE}Step 10: Updating package.json...${NC}"
# Remove Geth-related npm scripts
if [ -f "$PROJECT_DIR/package.json" ]; then
    # Create a minimal package.json for XDC Subnet
    cat > "$PROJECT_DIR/package.json" << 'EOF'
{
  "name": "src-chain-xdc-subnet",
  "version": "1.0.0",
  "description": "SRC Chain on XDC Subnet Framework",
  "scripts": {
    "xdc:start": "./start_xdc.sh",
    "xdc:subnet": "./start_xdc.sh"
  },
  "keywords": ["xdc", "subnet", "blockchain"],
  "author": "",
  "license": "MIT"
}
EOF
    echo -e "${GREEN}✓${NC} Updated package.json for XDC Subnet"
fi

echo ""
echo -e "${BLUE}Step 11: Creating XDC Subnet README...${NC}"
cat > "$PROJECT_DIR/README.md" << 'EOF'
# SRC Chain - XDC Subnet Framework

This project uses the XDC Subnet Framework for blockchain deployment.

## Quick Start

1. **Start XDC Subnet Generator**:
   ```bash
   ./start_xdc.sh
   # or
   npm run xdc:start
   ```

2. **Access Deployment Wizard**:
   - Local: `http://localhost:5210`
   - Remote: Create SSH tunnel first:
     ```bash
     ssh -N -L localhost:5210:localhost:5210 user@server -i key
     ```

3. **Configure Your Subnet**:
   - Number of validators: 7
   - Number of RPC nodes: 3
   - Network parameters
   - Token configuration

4. **Deploy**:
   - Follow the wizard instructions
   - Generated files will be in `generated/` directory

## Documentation

For detailed XDC Subnet documentation, visit:
- [XDC Network Docs](https://docs.xdc.network)
- [Subnet Deployment Guide](https://docs.xdc.network/xdcchain/developers/xdposchain_privatenet/)

## Files

- `start_xdc.sh` - XDC Subnet generator launcher
- `generated/` - Generated configuration files (created by wizard)
- `contracts/` - Smart contracts
EOF
echo -e "${GREEN}✓${NC} Created README.md"

echo ""
echo -e "${GREEN}=========================================${NC}"
echo -e "${GREEN}Migration Complete!${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "All Geth-based files have been removed."
echo "Your project is now ready for XDC Subnet Framework."
echo ""
echo "Next steps:"
echo "  1. Run: ./start_xdc.sh"
echo "  2. Access: http://localhost:5210"
echo "  3. Configure your subnet in the web wizard"
echo ""
echo -e "${YELLOW}Note:${NC} You may want to update your .env file for XDC Subnet configuration."
echo ""

