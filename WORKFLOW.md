# SRC Chain - Complete Workflow Explanation

## 🔄 How Validator Addresses Are Generated

### The Problem
When you start a **new blockchain**, validator addresses don't exist yet. They need to be:
1. **Generated** (created as Ethereum accounts)
2. **Stored** in keystore files
3. **Configured** in `genesis.json` (for pre-funding)
4. **Referenced** in `docker-compose.yml` (for mining/unlocking)

### Current Workflow (Before Fix)

**Problem**: Addresses are hardcoded in multiple places:
- `genesis.json` has hardcoded validator addresses
- `docker-compose.yml` has hardcoded validator addresses
- No way to dynamically generate addresses for N validators

### New Workflow (After Fix)

#### Step 1: Initialize Validator Accounts
```bash
./scripts/initialize-validators.sh
```

**What it does:**
1. Reads `NUM_VALIDATORS` from `.env` (default: 2)
2. For each validator:
   - Creates a new Ethereum account using `geth account new`
   - Stores the account in `validator{i}-data/keystore/`
   - Extracts the address
3. Updates `.env` file with `VALIDATOR1_ADDRESS`, `VALIDATOR2_ADDRESS`, etc.
4. Updates `genesis.json`:
   - Adds validator addresses to `alloc` section (pre-funds with 1M SRC each)
   - Updates `extraData` field for Clique consensus (lists all validators)

**Output:**
- `.env` file with validator addresses
- `genesis.json` updated with validator addresses
- Keystore files in `validator{i}-data/keystore/`

#### Step 2: Generate Docker Compose
```bash
./scripts/generate-docker-compose.sh
```

**What it does:**
1. Reads `NUM_VALIDATORS` and `NUM_RPC_NODES` from `.env`
2. Reads validator addresses from `.env` (`VALIDATOR1_ADDRESS`, etc.)
3. Generates `docker-compose.yml` dynamically:
   - Creates service definitions for all validators
   - Creates service definitions for all RPC nodes
   - Calculates ports dynamically:
     - Validator i: HTTP port `8545 + (i-1)*2`, WS port `8546 + (i-1)*2`
     - RPC node i: HTTP port `8549 + (i-1)` (or calculated based on validators)
   - Assigns IP addresses: `172.20.0.(9+i)` for validators
   - Uses validator addresses from `.env` for `--miner.etherbase` and `--unlock`

**Output:**
- `docker-compose.yml` file with all services configured

#### Step 3: Setup and Start
```bash
./scripts/setup.sh
```

**What it does:**
1. Initializes blockchain data directories (`geth init`)
2. Starts all containers using `docker-compose up -d`
3. Connects validators as peers

## 📋 Complete Setup Process for New Blockchain

### First Time Setup

```bash
# 1. Set number of validators and RPC nodes in .env
echo "NUM_VALIDATORS=3" >> .env
echo "NUM_RPC_NODES=2" >> .env
echo "VALIDATOR_PASSWORD=mySecurePassword" >> .env

# 2. Initialize validator accounts (generates addresses)
./scripts/initialize-validators.sh

# 3. Generate docker-compose.yml (uses addresses from .env)
./scripts/generate-docker-compose.sh

# 4. Setup and start the chain
./scripts/setup.sh
```

### What Happens Behind the Scenes

1. **Account Generation**:
   ```
   geth account new --datadir /data --password /dev/stdin
   ```
   - Creates a new Ethereum account
   - Generates a random private key
   - Derives the public address (0x...)
   - Encrypts and stores in keystore

2. **Genesis Configuration**:
   - Validator addresses are added to `genesis.json` `alloc` section
   - Each validator gets 1,000,000 SRC pre-funded
   - `extraData` field is updated with validator addresses for Clique consensus

3. **Docker Compose Generation**:
   - Reads validator addresses from `.env`
   - Creates service definitions dynamically
   - Configures ports, IPs, and volumes

4. **Chain Initialization**:
   - Each validator runs `geth init` with `genesis.json`
   - Blockchain state is initialized with pre-funded accounts
   - Validators can start mining immediately

## 🔍 How Addresses Are Stored

### Keystore Files
Location: `validator{i}-data/keystore/UTC--...--{address}`

Format: Encrypted JSON file containing:
- Encrypted private key
- Public address
- Encryption parameters

### Environment Variables
Location: `.env`

Format:
```bash
VALIDATOR1_ADDRESS=0x58442e5F81dF6Ee374B1a5a4835019EAD3968223
VALIDATOR2_ADDRESS=0x72617972142c685419F024032f55dD411247EF7a
VALIDATOR3_ADDRESS=0x...
```

### Genesis File
Location: `config/genesis.json`

Format:
```json
{
  "alloc": {
    "0x58442e5F81dF6Ee374B1a5a4835019EAD3968223": {
      "balance": "1000000000000000000000000",
      "comment": "Validator-1 - 1,000,000 SRC for operations"
    }
  },
  "extraData": "0x...{validator1_address}...{validator2_address}..."
}
```

## 🎯 Key Points

1. **Addresses are generated randomly** - Each time you run `initialize-validators.sh`, new addresses are created
2. **Addresses must match** - The address in keystore, `.env`, `genesis.json`, and `docker-compose.yml` must all match
3. **Genesis is immutable** - Once the chain starts, validator addresses in genesis cannot change
4. **Keystore is required** - Validators need the keystore file to unlock their accounts for mining

## 🔄 Workflow Summary

```
New Blockchain Setup:
┌─────────────────────────────────────┐
│ 1. Set NUM_VALIDATORS in .env      │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ 2. initialize-validators.sh         │
│    - Generates accounts             │
│    - Updates .env                   │
│    - Updates genesis.json           │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ 3. generate-docker-compose.sh      │
│    - Reads addresses from .env      │
│    - Generates docker-compose.yml   │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ 4. setup.sh                         │
│    - Initializes blockchain data    │
│    - Starts containers              │
│    - Connects peers                │
└─────────────────────────────────────┘
```

## ❓ FAQ

**Q: Where do validator addresses come from?**
A: They are randomly generated by `geth account new` when you run `initialize-validators.sh`.

**Q: Can I use my own addresses?**
A: Yes! Set `VALIDATOR1_ADDRESS`, etc. in `.env` before running `initialize-validators.sh`. The script will use existing addresses if keystores exist.

**Q: What if I want to add more validators later?**
A: Update `NUM_VALIDATORS` in `.env`, run `initialize-validators.sh` again, then `generate-docker-compose.sh`, then restart.

**Q: What happens if I delete validator data?**
A: The addresses are lost! You'll need to either:
- Restore from backup
- Generate new addresses and update genesis.json (requires re-initializing the chain)

**Q: Can docker-compose.yml be generic without generation?**
A: Docker Compose doesn't support loops or dynamic service generation natively. The generation script is the cleanest solution.

