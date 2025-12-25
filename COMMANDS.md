# SRC Chain - All Commands

## 🚀 Quick Setup

```bash
# 1. Create .env file
npm run init-env

# 2. Edit .env with your values
nano .env

# 3. Set treasury address
npm run set-treasury

# 4. Setup and start
npm run setup
```

---

## 📋 All Commands

### Network Management
```bash
npm start              # Start blockchain network
npm stop               # Stop blockchain network
npm run restart        # Restart network
npm run status         # Check container status
npm run connect        # Connect nodes as peers
```

### Logs
```bash
npm run logs           # View all logs (follow mode)
npm run logs:validator1 # Validator-1 logs
npm run logs:validator2 # Validator-2 logs
npm run logs:rpc       # RPC node logs
```

### Testing
```bash
npm test               # Test chain connectivity
npm run test:chain     # Test chain (same as above)
npm run test:bridge    # Test bridge contract
```

### Deployment
```bash
npm run deploy         # Deploy bridge contract
npm run deploy:contract # Deploy custom contract
npm run compile        # Compile contracts
```

### Transactions
```bash
npm run transfer       # Transfer from treasury (set RECIPIENT_ADDRESS, AMOUNT in .env)
npm run balance        # Check balance (set ADDRESS in .env or pass as arg)
```

### Configuration
```bash
npm run set-treasury   # Set treasury address in genesis
npm run validator-key  # Get validator private key
npm run init-env       # Create .env file from .env.example
```

### Setup
```bash
npm run setup          # Initial setup (first time only)
```

---

## ⚙️ Environment Variables (.env)

All variables are loaded from `.env` file automatically.

**Required:**
- `TREASURY_ADDRESS` - Treasury wallet address
- `PRIVATE_KEY` - For deployments
- `TREASURY_PRIVATE_KEY` - For transfers

**Optional:**
- `RPC_URL` - RPC endpoint (default: http://localhost:8549)
- `PUBLIC_RPC_URL` - Public RPC for MetaMask
- `BRIDGE_ADDRESS` - Bridge contract address
- `RECIPIENT_ADDRESS` - For transfers
- `AMOUNT` - For transfers
- `ADDRESS` - For balance check

---

## 📝 Examples

### Start Network
```bash
npm start
```

### Deploy Contract
```bash
# Set in .env: PRIVATE_KEY=0x...
npm run deploy
```

### Transfer Tokens
```bash
# Set in .env:
# RECIPIENT_ADDRESS=0x...
# AMOUNT=1000000
npm run transfer
```

### Check Balance
```bash
# Option 1: Set in .env
# ADDRESS=0x...
npm run balance

# Option 2: Pass as argument
ADDRESS=0x... npm run balance
```

---

**All commands use npm scripts with .env file - no manual variable setting needed!**

