# SRC Chain - Complete Setup Guide

## 🎯 Overview

SRC Chain is a blockchain network with native SRC token configured in genesis. This guide will walk you through setting up the entire chain from scratch, deploying contracts, and testing everything.

### What You'll Build

- **Blockchain Network**: 2 Validator nodes + 1 RPC node
- **Native SRC Token**: 1 billion SRC tokens (configured in genesis)
- **Bridge Contract**: For cross-chain operations
- **Full Testing**: Complete verification of all components

---

## 📋 Prerequisites

Before you begin, ensure you have the following installed:

### Required Software

1. **Docker** (v20.10.25 or later)
   ```bash
   # Check if installed
   docker --version
   
   # If not installed, install Docker Desktop:
   # macOS: https://docs.docker.com/desktop/install/mac-install/
   # Linux: https://docs.docker.com/engine/install/
   ```

2. **Docker Compose** (v2.12.2 or later)
   ```bash
   # Check if installed
   docker-compose --version
   
   # Usually comes with Docker Desktop
   ```

3. **Node.js** (v16 or later)
   ```bash
   # Check if installed
   node --version
   
   # If not installed:
   # macOS: brew install node
   # Linux: https://nodejs.org/
   ```

4. **Git**
   ```bash
   # Check if installed
   git --version
   ```

### System Requirements

- **OS**: macOS, Linux, or Windows (with WSL2)
- **RAM**: Minimum 4GB, Recommended 8GB+
- **Disk Space**: At least 10GB free
- **CPU**: 2+ cores recommended

---

## 🎨 Web UI (Recommended)

**Quick Start with Web Interface**:

```bash
# Install dependencies
npm install

# Start blockchain
npm run start

# Start web UI (in another terminal)
npm run ui
```

Then open **http://localhost:3000** in your browser!

The UI provides:
- ✅ Start/Stop blockchain
- ✅ Send transactions
- ✅ Deploy contracts
- ✅ Monitor network
- ✅ Add new nodes
- ✅ Check balances

See [UI.md](UI.md) for full UI documentation.

---

## 🚀 Step-by-Step Setup Guide

### Step 1: Clone the Repository

```bash
# Clone the repository
git clone <YOUR_REPO_URL>
cd src-ecosystem/src-chain

# Verify you're in the right directory
pwd
# Should show: .../src-ecosystem/src-chain
```

### Step 2: Install Dependencies

```bash
# Install Node.js dependencies
npm install

# Verify installation
npm list --depth=0
```

**Expected Output**: You should see `ethers`, `hardhat`, and related packages installed.

### Step 3: Check Prerequisites

```bash
# Verify Docker is running
docker ps

# If Docker is not running:
# macOS: Open Docker Desktop application
# Linux: sudo systemctl start docker

# Verify Docker Compose
docker-compose --version

# Verify Node.js
node --version
npm --version
```

**Troubleshooting**:
- If `docker ps` fails: Start Docker Desktop or Docker daemon
- If Node.js version is < 16: Update Node.js to v16 or later

### Step 4: Set Treasury Address

**Important**: Before starting the chain, you need to set your treasury wallet address in the genesis file.

```bash
# Set your treasury wallet address
export TREASURY_ADDRESS=0xYourTreasuryWalletAddress

# Update genesis.json
npm run set-treasury

# Verify the change
cat config/genesis.json | grep -A 3 "0xYourTreasuryWalletAddress"
```

**What This Does**: 
- Updates `genesis.json` with your treasury address
- Allocates 1 billion SRC tokens to your treasury wallet
- This is the total supply of SRC tokens

**If You Don't Have a Treasury Address Yet**:
```bash
# Generate a new wallet (for testing only)
node -e "const { ethers } = require('ethers'); const w = ethers.Wallet.createRandom(); console.log('Address:', w.address); console.log('Private Key:', w.privateKey);"

# Use the generated address as your treasury address
```

### Step 5: Start the Chain

```bash
# Make setup script executable
chmod +x scripts/setup.sh

# Start the chain (this will take 1-2 minutes)
# The setup script automatically runs in detached mode (-d)
./scripts/setup.sh
```

**Important**: The setup script uses `docker-compose up -d` which runs containers in the **background (detached mode)**. This means:
- ✅ Containers keep running even if you close the terminal
- ✅ You can use the terminal for other tasks
- ✅ To view logs, use: `docker-compose logs -f`
- ✅ To stop, use: `docker-compose down`

**If you want to start manually** (instead of using setup.sh):
```bash
# Start in detached mode (background) - RECOMMENDED
sudo docker-compose up -d

# OR start in foreground (logs will stream, terminal blocked)
sudo docker-compose up

# After starting, connect validators
sudo ./scripts/connect-validators.sh
```

**What Happens**:
1. ✅ Checks Docker installation
2. ✅ Initializes validator accounts (if not already done)
3. ✅ Starts all 3 nodes (validator-1, validator-2, rpc-node)
4. ✅ Connects validators as peers
5. ✅ Verifies nodes are running

**Expected Output**:
```
=========================================
SRC Chain Setup Script
=========================================
✓ Docker and Docker Compose are installed
✓ Docker daemon is running
✓ Validator-1 initialized
✓ Validator-2 initialized
✓ Validator-1 is running
✓ Validator-2 is running
✓ RPC node is running
✓ Validators connected successfully
Setup Complete!
```

**Troubleshooting**:
- If you see network errors: Run `docker network prune` to clean up old networks
- If containers fail to start: Check `docker-compose logs` for errors
- If ports are in use: Stop other services using ports 8545-8550, 30303-30305

### Step 6: Verify Chain is Running

```bash
# Check containers are running
docker-compose ps

# Expected: 3 containers all showing "Up" status

# Check block production (should show increasing block numbers)
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'

# Expected: {"jsonrpc":"2.0","id":1,"result":"0x1234"} (hex number)
```

**Wait 10-30 seconds** after starting, then check block numbers again - they should be increasing.

### Step 7: Verify Treasury Balance

```bash
# Replace with your treasury address from Step 4
TREASURY_ADDRESS=0x19780df188f4a62e727dba9fb38af6622a848dab
TREASURY_ADDRESS=0xdCA03dF5864603c364f0B91715228Ee79d54b6a6

# Check treasury balance
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"eth_getBalance\",\"params\":[\"$TREASURY_ADDRESS\",\"latest\"],\"id\":1}"

# Convert to SRC (using Python)
curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"eth_getBalance\",\"params\":[\"$TREASURY_ADDRESS\",\"latest\"],\"id\":1}" | \
  python3 -c "import sys, json; result = json.load(sys.stdin); balance = int(result.get('result', '0x0'), 16); print(f'Treasury Balance: {balance / 1e18:,.0f} SRC')"

# Expected: Treasury Balance: 1,000,000,000 SRC (1 billion)
```

### Step 8: Run Comprehensive Chain Test

```bash
# Run the automated chain test
npm run test-chain
```

**Expected Output**:
```
=========================================
Testing SRC Chain
=========================================

Testing Validator-1 (http://localhost:8545)...
  ✓ Chain ID: 2024
  ✓ Latest Block: 1234
  ✓ Block Hash: 0x...
  ✓ Mining: Yes
  ✓ Validator-1 is operational

Testing Validator-2 (http://localhost:8547)...
  ✓ Chain ID: 2024
  ✓ Latest Block: 1234
  ✓ Mining: Yes
  ✓ Validator-2 is operational

Testing RPC Node (http://localhost:8549)...
  ✓ Chain ID: 2024
  ✓ Latest Block: 1234
  ✓ Mining: No
  ✓ RPC Node is operational

Testing Node Connectivity...
  ✓ Nodes are synced (block difference: 0)

=========================================
Chain Test Complete!
=========================================
```

### Step 9: Compile Smart Contracts

```bash
# Compile all contracts
npm run compile

# Expected output:
# Compiled 1 Solidity file successfully (evm target: paris).
```

**What Gets Compiled**:
- `SRCBridge.sol` - Native token bridge contract
- Other contracts in the `contracts/` directory

### Step 10: Get Validator Private Key

You'll need a private key to deploy contracts. Use one of the validator accounts:

```bash
# Get validator-1 private key
node scripts/get-validator-key.js

# Expected output:
# Validator 1 Account:
#   Address: 0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
#   Private Key: 0x9e17f39f20c9ebe270d8183b45ac1e35569f17507c51bb3dfd69e1fcb4630cea
#
# Use this private key for deployment:
# export PRIVATE_KEY=0x9e17f39f20c9ebe270d8183b45ac1e35569f17507c51bb3dfd69e1fcb4630cea
```

**Save this private key** - you'll need it for deployment.

### Step 11: Deploy Bridge Contract

```bash
# Set environment variables
export TREASURY_ADDRESS=0x19780df188f4a62e727dba9fb38af6622a848dab
export PRIVATE_KEY=0x9e17f39f20c9ebe270d8183b45ac1e35569f17507c51bb3dfd69e1fcb4630cea
export RPC_URL=http://localhost:8545

# Deploy bridge contract
npm run deploy
```

**Expected Output**:
```
=========================================
Deploying SRC Bridge to SRC Chain
=========================================

Note: SRC is a native token configured in genesis.json
      No ERC20 token contract deployment needed.

Connected to: http://localhost:8545
Deployer address: 0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
Treasury address: 0x19780df188f4a62e727dba9fb38af6622a848dab

Deployer balance: 999999.9 SRC

Deploying SRC Bridge (Native Token Bridge)...
  Transaction hash: 0x...
  Waiting for transaction to be mined...
✓ SRC Bridge deployed at: 0x...

Verifying bridge deployment...
  Treasury: 0x19780df188f4a62e727dba9fb38af6622a848dab
  Admin: 0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
  Active: Yes

✓ Deployment info saved to: deployments/deployment.json

=========================================
Deployment Complete!
=========================================

Contract Addresses:
  SRC Bridge: 0x...
  Treasury:   0x19780df188f4a62e727dba9fb38af6622a848dab

Network: Chain ID 2024
Block Number: 1234
```

**Save the Bridge Address** - you'll need it for testing.

### Step 12: View Deployment Info

```bash
# View deployment information
cat deployments/deployment.json | python3 -m json.tool

# Expected output shows:
# - Bridge contract address
# - Treasury address
# - Network details
# - Transaction hashes
```

### Step 13: Transfer SRC from Treasury (Optional)

If you need to send SRC tokens to other addresses:

```bash
# Get treasury private key (you'll need to set this securely)
# For testing, you can export it:
export TREASURY_PRIVATE_KEY=0xYourTreasuryPrivateKey

# Transfer SRC to an address
export RECIPIENT_ADDRESS=0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
export AMOUNT=1000000  # Amount in SRC (1 million)

# Execute transfer
npm run transfer-from-treasury
```

**Expected Output**:
```
=========================================
Transfer SRC from Treasury Wallet
=========================================

Connected to: http://localhost:8545
Treasury address: 0x19780df188f4a62e727dba9fb38af6622a848dab
Recipient address: 0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
Amount: 1000000 SRC

Treasury balance: 1000000000.0 SRC

Sending transaction...
  Transaction hash: 0x...
  Waiting for confirmation...
✓ Transaction confirmed in block 1235

=========================================
Transfer Complete!
=========================================

Recipient balance: 1000000.0 SRC
Treasury balance: 999000000.0 SRC
```

### Step 14: Test Bridge Contract

```bash
# Set environment variables (use the bridge address from Step 11)
export BRIDGE_ADDRESS=0x...  # From deployments/deployment.json
export PRIVATE_KEY=0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe  # Validator key
export RPC_URL=http://localhost:8545

# Run bridge tests
npm run test-bridge
```

**Expected Output**:
```
=========================================
Test SRC Bridge (Native Token)
=========================================

Connected to: http://localhost:8545
User address: 0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
Bridge address: 0x...

User balance: 999999.9 SRC

Test 1: Check bridge status...
  Active: Yes
  Treasury: 0x19780df188f4a62e727dba9fb38af6622a848dab
  Admin: 0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe
  Bridge Balance: 0.0 SRC

Test 2: Deposit SRC to bridge (XDC_MAINNET)...
  Transaction hash: 0x...
  Waiting for confirmation...
  ✓ Deposit confirmed in block 1236
  Deposit ID: 0x...
  Amount: 100.0 SRC
  Target Chain: XDC_MAINNET

Test 3: Check locked balance...
  Locked Balance: 100.0 SRC

Test 4: Check bridge balance...
  Bridge Balance: 100.0 SRC

=========================================
Bridge Test Complete!
=========================================
```

---

## ✅ Verification Checklist

Run through this checklist to verify everything is working:

### Network Status
- [ ] All 3 containers are running (`docker-compose ps`)
- [ ] Block numbers are increasing (check every 10 seconds)
- [ ] Validators are connected (1 peer each)
- [ ] Chain ID is 2024

### Token Configuration
- [ ] Treasury has 1,000,000,000 SRC balance
- [ ] Validator-1 has 1,000,000 SRC balance
- [ ] Validator-2 has 1,000,000 SRC balance

### Contracts
- [ ] Bridge contract deployed successfully
- [ ] Bridge address saved in `deployments/deployment.json`
- [ ] Bridge is active and accessible

### Testing
- [ ] `npm run test-chain` passes all tests
- [ ] `npm run test-bridge` passes all tests
- [ ] Can deposit SRC to bridge
- [ ] Bridge balance increases after deposit

---

## 🔧 Complete Test Suite

### Quick Test Commands

```bash
# 1. Test chain connectivity
npm run test-chain

# 2. Test bridge functionality
npm run test-bridge

# 3. Check specific RPC endpoint
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'

# 4. Check mining status
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_mining","params":[],"id":1}'

# 5. Check peer count
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}'
```

### Manual Testing Script

Create a test file `test-manual.js`:

```javascript
const { ethers } = require("ethers");

async function manualTest() {
  console.log("=== Manual Chain Test ===\n");
  
  const provider = new ethers.JsonRpcProvider("http://localhost:8545");
  
  // Test 1: Chain Info
  const network = await provider.getNetwork();
  console.log(`✓ Chain ID: ${network.chainId}`);
  
  // Test 2: Block Number
  const blockNumber = await provider.getBlockNumber();
  console.log(`✓ Latest Block: ${blockNumber}`);
  
  // Test 3: Treasury Balance
  const treasury = "0x19780df188f4a62e727dba9fb38af6622a848dab";
  const balance = await provider.getBalance(treasury);
  console.log(`✓ Treasury Balance: ${ethers.formatEther(balance)} SRC`);
  
  // Test 4: Validator Balance
  const validator = "0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe";
  const validatorBalance = await provider.getBalance(validator);
  console.log(`✓ Validator Balance: ${ethers.formatEther(validatorBalance)} SRC`);
  
  // Test 5: Gas Price
  const feeData = await provider.getFeeData();
  console.log(`✓ Gas Price: ${ethers.formatUnits(feeData.gasPrice, "gwei")} gwei`);
  
  console.log("\n=== All Tests Passed! ===");
}

manualTest().catch(console.error);
```

Run it:
```bash
node test-manual.js
```

---

## 📊 Network Information

### Endpoints

| Node | RPC Endpoint | WebSocket | Purpose |
|------|-------------|-----------|---------|
| Validator-1 | `http://localhost:8545` | `ws://localhost:8546` | Mining/Validating |
| Validator-2 | `http://localhost:8547` | `ws://localhost:8548` | Mining/Validating |
| RPC Node | `http://localhost:8549` | `ws://localhost:8550` | Read-only access |

### Network Parameters

- **Chain ID**: 2024
- **Network ID**: 2024
- **Consensus**: Clique (Proof of Authority)
- **Block Time**: 5 seconds
- **Gas Limit**: 134,217,728 (128M)
- **Token**: Native SRC (1 billion total supply)

### Pre-configured Accounts

- **Treasury**: `0x19780df188f4a62e727dba9fb38af6622a848dab` (1B SRC)
- **Validator-1**: `0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe` (1M SRC)
- **Validator-2**: `0xEBa385aF942f897266Dbd1cDCEF095D761fCb175` (1M SRC)

---

## 🛠️ Common Operations

### Start/Stop Chain

```bash
# Start chain in BACKGROUND (detached mode) - RECOMMENDED
# This allows you to use the terminal for other tasks
docker-compose up -d

# Start chain in FOREGROUND (logs stream, terminal blocked)
docker-compose up
# Press Ctrl+C to stop (containers will stop)

# Stop chain (keeps data, containers remain)
docker-compose stop

# Start again (if stopped with 'stop')
docker-compose start

# Stop and remove containers (keeps data)
docker-compose down

# Stop and delete everything (WARNING: deletes blockchain data)
docker-compose down -v
```

**Running in Background vs Foreground**:
- **Background (`-d`)**: Containers run in background, you can use terminal for other tasks
- **Foreground (no `-d`)**: Logs stream to terminal, terminal is blocked until you press Ctrl+C

### View Logs

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f validator-1
docker-compose logs -f validator-2
docker-compose logs -f rpc-node

# Last 50 lines
docker-compose logs --tail=50 validator-1
```

### Check Status

```bash
# Container status
docker-compose ps

# Resource usage
docker stats

# Network status
docker network ls
docker network inspect src-chain_src-chain
```

---

## 🐛 Troubleshooting

### Issue: Containers won't start

**Solution**:
```bash
# Check logs
docker-compose logs

# Remove old networks
docker network prune

# Clean restart
docker-compose down -v
./scripts/setup.sh
```

### Issue: Port already in use

**Solution**:
```bash
# Find process using port
lsof -i :8545

# Kill process (replace PID)
kill -9 <PID>

# Or change ports in docker-compose.yml
```

### Issue: Validators not connecting

**Solution**:
```bash
# Manually connect validators
./scripts/connect-validators.sh

# Check if containers are on same network
docker network inspect src-chain_src-chain
```

### Issue: Genesis file error

**Solution**:
```bash
# Validate JSON
cat config/genesis.json | python3 -m json.tool

# Re-initialize if genesis changed
./scripts/reinitialize-with-new-genesis.sh
```

### Issue: Treasury balance is zero

**Solution**:
```bash
# Verify treasury address in genesis
cat config/genesis.json | grep -A 2 "0x19780df188f4a62e727dba9fb38af6622a848dab"

# If address doesn't match, update it
export TREASURY_ADDRESS=0x19780df188f4a62e727dba9fb38af6622a848dab
npm run set-treasury

# Re-initialize chain
./scripts/reinitialize-with-new-genesis.sh
```

### Issue: Docker daemon not running

**Solution**:
```bash
# macOS
open -a Docker

# Linux
sudo systemctl start docker
sudo systemctl enable docker  # Start on boot
```

### Issue: npm install fails

**Solution**:
```bash
# Clear npm cache
npm cache clean --force

# Remove node_modules and reinstall
rm -rf node_modules package-lock.json
npm install
```

---

## 📁 Project Structure

```
src-chain/
├── config/
│   ├── genesis.json          # Genesis block configuration
│   └── password.txt          # Validator account passwords
├── contracts/
│   ├── SRCBridge.sol         # Native token bridge contract
│   └── SRCToken.sol          # (Deprecated - using native token)
├── scripts/
│   ├── setup.sh              # Main setup script
│   ├── deploy-contracts.js   # Deploy bridge contract
│   ├── test-chain.js         # Chain connectivity test
│   ├── test-bridge.js        # Bridge functionality test
│   ├── set-treasury-address.js # Set treasury in genesis
│   ├── transfer-from-treasury.js # Transfer SRC from treasury
│   ├── connect-validators.sh # Connect validators as peers
│   └── get-validator-key.js  # Get validator private key
├── deployments/
│   └── deployment.json       # Deployed contract addresses
├── validator1-data/          # Validator-1 blockchain data
├── validator2-data/          # Validator-2 blockchain data
├── rpc-node-data/            # RPC node blockchain data
├── docker-compose.yml        # Docker Compose configuration
├── hardhat.config.js         # Hardhat configuration
├── package.json              # Node.js dependencies
└── README.md                 # This file
```

---

## 🔐 Security Notes

⚠️ **Important Security Considerations**:

1. **Private Keys**: Never commit private keys to version control
2. **Treasury Key**: Store treasury private key securely (use hardware wallet for production)
3. **RPC Access**: Restrict RPC endpoints in production (don't allow `0.0.0.0/0`)
4. **Passwords**: Change default passwords before production
5. **Network**: Use private subnets for validators in production

---

## 🚀 Next Steps

After successful setup:

1. ✅ **Deploy Bridge Contract** - Done in Step 11
2. ✅ **Test Bridge Operations** - Done in Step 14
3. 🔄 **Integrate with Applications** - Use RPC endpoints to connect your apps
4. 🔄 **Deploy Other Contracts** - Deploy your smart contracts to the chain
5. 🔄 **Monitor Production** - Set up monitoring and alerts

---

## 📚 Additional Resources

### API Documentation

- **JSON-RPC API**: Standard Ethereum JSON-RPC 2.0
- **Methods Available**: `eth_*`, `net_*`, `web3_*`, `admin_*`, `personal_*`

### Example API Calls

```bash
# Get chain ID
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}'

# Get account balance
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_getBalance","params":["0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe","latest"],"id":1}'

# Send transaction (unlock account first)
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_sendTransaction","params":[{"from":"0x...","to":"0x...","value":"0x1000000000000000000"}],"id":1}'
```

### Integration Examples

**Using ethers.js**:
```javascript
const { ethers } = require("ethers");

const provider = new ethers.JsonRpcProvider("http://localhost:8545");
const wallet = new ethers.Wallet("0xYOUR_PRIVATE_KEY", provider);

// Get balance
const balance = await provider.getBalance("0x...");
console.log(`Balance: ${ethers.formatEther(balance)} SRC`);

// Send transaction
const tx = await wallet.sendTransaction({
  to: "0x...",
  value: ethers.parseEther("100") // 100 SRC
});
await tx.wait();
```

**Using web3.js**:
```javascript
const Web3 = require('web3');
const web3 = new Web3('http://localhost:8545');

// Get balance
const balance = await web3.eth.getBalance('0x...');
console.log(`Balance: ${web3.utils.fromWei(balance, 'ether')} SRC`);
```

---

## 📞 Support

If you encounter issues:

1. Check the **Troubleshooting** section above
2. Review logs: `docker-compose logs`
3. Verify prerequisites are installed correctly
4. Check GitHub issues (if applicable)

---

## 🎉 Success!

If you've completed all steps and all tests pass, congratulations! 🎊

Your SRC Chain is now:
- ✅ Running with 3 nodes
- ✅ Producing blocks every 5 seconds
- ✅ Native SRC token configured (1 billion supply)
- ✅ Bridge contract deployed
- ✅ Ready for development and testing

You can now:
- Deploy your own smart contracts
- Build applications on top of SRC Chain
- Test cross-chain bridge operations
- Integrate with your existing systems

Happy building! 🚀
