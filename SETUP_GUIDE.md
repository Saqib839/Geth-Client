# Quick Setup Guide - Dynamic Validators

## 🚀 Quick Start (New Blockchain)

```bash
# 1. Set your configuration
cp .env.example .env
# Edit .env and set:
#   NUM_VALIDATORS=3
#   NUM_RPC_NODES=2
#   VALIDATOR_PASSWORD=yourSecurePassword

# 2. Initialize validator accounts (generates addresses)
./scripts/initialize-validators.sh

# 3. Generate docker-compose.yml (uses addresses from .env)
./scripts/generate-docker-compose.sh

# 4. Setup and start the chain
./scripts/setup.sh
```

## 📝 Step-by-Step Explanation

### Step 1: Initialize Validator Accounts

**Purpose**: Generate Ethereum accounts for validators

**Command**: `./scripts/initialize-validators.sh`

**What it does**:
- Creates `NUM_VALIDATORS` Ethereum accounts
- Stores them in `validator{i}-data/keystore/`
- Updates `.env` with `VALIDATOR1_ADDRESS`, `VALIDATOR2_ADDRESS`, etc.
- Updates `genesis.json`:
  - Adds validator addresses to `alloc` (pre-funds with 1M SRC)
  - Updates `extraData` for Clique consensus

**Output**:
```
Validator Addresses:
  VALIDATOR1_ADDRESS=0x58442e5F81dF6Ee374B1a5a4835019EAD3968223
  VALIDATOR2_ADDRESS=0x72617972142c685419F024032f55dD411247EF7a
  ...
```

### Step 2: Generate Docker Compose

**Purpose**: Create `docker-compose.yml` with dynamic validators

**Command**: `./scripts/generate-docker-compose.sh`

**What it does**:
- Reads `NUM_VALIDATORS` and `NUM_RPC_NODES` from `.env`
- Reads validator addresses from `.env`
- Generates `docker-compose.yml` with:
  - All validator services
  - All RPC node services
  - Correct ports, IPs, and configurations

**Output**: `docker-compose.yml` file

### Step 3: Setup and Start

**Purpose**: Initialize blockchain and start nodes

**Command**: `./scripts/setup.sh`

**What it does**:
- Initializes blockchain data (`geth init`)
- Starts all containers
- Connects validators as peers

## 🔄 Complete Workflow

```
┌─────────────────────────────────────────┐
│ .env Configuration                      │
│ NUM_VALIDATORS=3                        │
│ NUM_RPC_NODES=2                         │
│ VALIDATOR_PASSWORD=...                  │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│ initialize-validators.sh                │
│ • Generates accounts                    │
│ • Updates .env with addresses           │
│ • Updates genesis.json                  │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│ generate-docker-compose.sh              │
│ • Reads addresses from .env            │
│ • Generates docker-compose.yml          │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│ setup.sh                                 │
│ • Initializes blockchain                │
│ • Starts containers                     │
│ • Connects peers                        │
└─────────────────────────────────────────┘
```

## 📋 File Locations

### Configuration Files
- `.env` - Environment variables (validator addresses, counts, passwords)
- `config/genesis.json` - Genesis block configuration (pre-funded addresses)
- `docker-compose.yml` - Docker services (generated dynamically)

### Data Directories
- `validator{i}-data/` - Blockchain data for validator i
  - `keystore/` - Encrypted account files
  - `geth/` - Blockchain database
- `rpc-node{i}-data/` - Blockchain data for RPC node i

## 🎯 Key Points

1. **Addresses are generated** - Run `initialize-validators.sh` to create new accounts
2. **Addresses are stored** - In `.env`, `genesis.json`, and keystore files
3. **docker-compose.yml is generated** - Not manually edited, generated from `.env`
4. **Genesis is immutable** - Once chain starts, addresses in genesis can't change

## ❓ Common Questions

**Q: How do I add more validators?**
```bash
# 1. Update .env
echo "NUM_VALIDATORS=5" >> .env

# 2. Generate new accounts
./scripts/initialize-validators.sh

# 3. Regenerate docker-compose
./scripts/generate-docker-compose.sh

# 4. Restart
docker-compose down
./scripts/setup.sh
```

**Q: Can I use existing addresses?**
```bash
# Set addresses in .env before running initialize-validators.sh
echo "VALIDATOR1_ADDRESS=0xYourAddress" >> .env
echo "VALIDATOR2_ADDRESS=0xYourAddress2" >> .env

# Then run initialize-validators.sh (it will use existing if keystores exist)
```

**Q: What if I lose validator data?**
```bash
# If you have the addresses in .env, you can:
# 1. Restore keystore files (if backed up)
# 2. Or generate new addresses and re-initialize chain
```

## 🔧 Troubleshooting

**Problem**: Validator addresses not found
```bash
# Solution: Run initialize-validators.sh
./scripts/initialize-validators.sh
```

**Problem**: docker-compose.yml doesn't match NUM_VALIDATORS
```bash
# Solution: Regenerate docker-compose.yml
./scripts/generate-docker-compose.sh
```

**Problem**: Validators can't unlock accounts
```bash
# Check: Addresses in .env match keystore files
# Check: VALIDATOR_PASSWORD is correct
# Check: genesis.json has validator addresses in alloc
```

