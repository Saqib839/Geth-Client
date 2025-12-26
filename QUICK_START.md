# SRC Chain - Quick Start Guide

## 🚀 Setup (First Time)

### 1. Initialize Environment
```bash
npm run init-env
# This creates .env from .env.example
```

### 2. Edit .env File
```bash
nano .env
# Or use your favorite editor
```

**Required variables:**
- `TREASURY_ADDRESS` - Your treasury wallet address
- `PRIVATE_KEY` - Private key for deployments
- `TREASURY_PRIVATE_KEY` - Treasury private key (for transfers)

### 3. Set Treasury Address
```bash
npm run set-treasury
```

### 4. Setup and Start
```bash
npm run setup
```

---

## 📋 Daily Operations

### Start/Stop Network
```bash
# Start
npm start

# Stop
npm stop

# Restart
npm run restart

# Check status
npm run status
```

### View Logs
```bash
# All logs
npm run logs

# Specific node
npm run logs:validator1
npm run logs:validator2
npm run logs:rpc
```

### Connect Nodes
```bash
npm run connect
```

### Test Chain
```bash
npm test
# Or
npm run test:chain
```

### Deploy Contracts
```bash
npm run deploy
```

### Test Bridge
```bash
npm run test:bridge
```

### Transfer from Treasury
```bash
# Set in .env or export:
export RECIPIENT_ADDRESS=0x...
export AMOUNT=1000000
npm run transfer
```

### Check Balance
```bash
# Set in .env or pass as argument:
ADDRESS=0x... npm run balance
# Or
npm run balance 0x...
```

### Get Validator Key
```bash
npm run validator-key
```

---

## ⚙️ Environment Variables

All variables are in `.env` file. Copy from `.env.example`:

```bash
cp .env.example .env
```

**Key Variables:**
- `RPC_URL` - RPC endpoint (default: http://localhost:8549)
- `PUBLIC_RPC_URL` - Public RPC for MetaMask
- `TREASURY_ADDRESS` - Treasury wallet
- `PRIVATE_KEY` - For deployments
- `TREASURY_PRIVATE_KEY` - For transfers
- `BRIDGE_ADDRESS` - Bridge contract address (after deployment)

---

## 📝 All Available Commands

```bash
# Setup
npm run setup              # Initial setup
npm run init-env           # Create .env file

# Network Management
npm start                  # Start network
npm stop                   # Stop network
npm run restart            # Restart network
npm run status             # Check status
npm run connect            # Connect nodes

# Logs
npm run logs               # All logs
npm run logs:validator1    # Validator-1 logs
npm run logs:validator2    # Validator-2 logs
npm run logs:rpc           # RPC node logs

# Testing
npm test                   # Test chain
npm run test:chain         # Test chain
npm run test:bridge        # Test bridge

# Deployment
npm run deploy             # Deploy bridge contract
npm run deploy:contract    # Deploy custom contract

# Transactions
npm run transfer           # Transfer from treasury
npm run balance            # Check balance

# Configuration
npm run set-treasury       # Set treasury address
npm run validator-key      # Get validator private key
npm run compile            # Compile contracts
```

---

## 🎯 Common Workflows

### First Time
```bash
npm run init-env           # Create .env
# Edit .env file
npm run set-treasury       # Set treasury
npm run setup              # Setup and start
```

### Daily Use
```bash
npm start                  # Start network
npm test                   # Test
npm run deploy             # Deploy contracts
npm run logs               # View logs
```

### Make Transaction
```bash
# Edit .env:
# RECIPIENT_ADDRESS=0x...
# AMOUNT=1000000
npm run transfer
```

---

**That's it! Much simpler with npm scripts and .env file.**


