# Native SRC Token Setup Guide

## Overview

According to XDC Network guidance, the SRC token is configured as a **native token** in the genesis file, not as a separate ERC20 contract. The native token serves as the chain's gas token.

## Token Configuration

### Token Details
- **Name**: SRC
- **Symbol**: SRC
- **Decimals**: 18
- **Total Supply**: 1,000,000,000 SRC (1 billion)
- **Type**: Native token (configured in genesis.json)

### Genesis Allocation

The total supply is allocated in `config/genesis.json`:

```json
{
  "alloc": {
    "0xTREASURY_WALLET_ADDRESS": {
      "balance": "1000000000000000000000000000",
      "comment": "Company Treasury - 1,000,000,000 SRC (1 billion) - Total Supply"
    },
    "0xDAeF06C0f7824467d497612F1B0F81FECc47AeAe": {
      "balance": "1000000000000000000000000",
      "comment": "Validator-1 - 1,000,000 SRC for operations"
    },
    "0xEBa385aF942f897266Dbd1cDCEF095D761fCb175": {
      "balance": "1000000000000000000000000",
      "comment": "Validator-2 - 1,000,000 SRC for operations"
    }
  }
}
```

## Setup Steps

### Step 1: Set Treasury Address

Before initializing the chain, set your treasury wallet address:

```bash
# Set your treasury wallet address
export TREASURY_ADDRESS=0xYourTreasuryWalletAddress

# Update genesis.json
npm run set-treasury
# Or manually:
node scripts/set-treasury-address.js
```

### Step 2: Initialize Chain

```bash
# Initialize and start the network
./scripts/setup.sh
```

This will:
- Initialize validator accounts
- Start all nodes using Docker Compose
- Connect validators as peers

### Step 3: Deploy Bridge Contract

```bash
# Set environment variables
export TREASURY_ADDRESS=0xYourTreasuryWalletAddress
export PRIVATE_KEY=0xYourDeployerPrivateKey
export RPC_URL=http://localhost:8545

# Deploy bridge contract
npm run deploy
```

The bridge contract works with native SRC tokens (not ERC20).

### Step 4: Transfer SRC from Treasury

To distribute SRC tokens from treasury:

```bash
# Set environment variables
export TREASURY_PRIVATE_KEY=0xYourTreasuryPrivateKey
export RECIPIENT_ADDRESS=0xRecipientAddress
export AMOUNT=1000000  # Amount in SRC (not wei)
export RPC_URL=http://localhost:8545

# Transfer SRC
npm run transfer-from-treasury
# Or manually:
node scripts/transfer-from-treasury.js
```

### Step 5: Test Bridge

```bash
# Set environment variables
export PRIVATE_KEY=0xYourTestAccountPrivateKey
export RPC_URL=http://localhost:8545

# Test bridge deposit
npm run test-bridge
# Or manually:
node scripts/test-bridge.js
```

## Bridge Usage

### Deposit SRC to Bridge

```javascript
const { ethers } = require("ethers");

const provider = new ethers.JsonRpcProvider("http://localhost:8545");
const wallet = new ethers.Wallet(PRIVATE_KEY, provider);
const bridgeAddress = "0x..."; // From deployment.json

// Bridge ABI
const bridgeABI = [
  "function deposit(uint8 targetChain) payable",
  "function getBridgeBalance() view returns (uint256)",
  "function getLockedBalance(address) view returns (uint256)"
];

const bridge = new ethers.Contract(bridgeAddress, bridgeABI, wallet);

// Deposit 100 SRC to XDC Mainnet (targetChain: 0 = XDC_MAINNET)
const tx = await bridge.deposit(0, {
  value: ethers.parseEther("100")
});
await tx.wait();
```

### Target Chains

- `0` = XDC_MAINNET
- `1` = ETHEREUM
- `2` = BSC
- `3` = POLYGON

## Key Differences: Native Token vs ERC20

| Aspect | Native Token (Current) | ERC20 Token (Old) |
|--------|------------------------|-------------------|
| Configuration | Genesis file | Smart contract |
| Gas Token | Yes (native) | No (separate) |
| Transfers | `msg.value` | `token.transfer()` |
| Bridge | Native SRC | ERC20 tokens |
| Supply | Fixed in genesis | Mutable via contract |
| XDC Recommended | ✅ Yes | ❌ No |

## Important Notes

1. **No ERC20 Contract**: SRC is not deployed as a contract. It's the native token.

2. **Total Supply**: The total supply (1B SRC) is the sum of all allocations in genesis.json.

3. **Treasury Distribution**: All SRC tokens start in the treasury wallet. Use `transfer-from-treasury.js` to distribute.

4. **Bridge Contract**: The bridge contract (`SRCBridge.sol`) works with native SRC tokens using `msg.value`.

5. **Token Name/Symbol**: While configured in genesis comments, the actual name/symbol may need to be set via client configuration or are hardcoded in the client.

## Troubleshooting

### Treasury address not set
```bash
# Check genesis.json
cat config/genesis.json | grep TREASURY

# Set treasury address
TREASURY_ADDRESS=0x... npm run set-treasury
```

### Insufficient balance
```bash
# Check treasury balance
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_getBalance","params":["0xTREASURY_ADDRESS","latest"],"id":1}'
```

### Bridge not deployed
```bash
# Check deployment file
cat deployments/deployment.json

# Deploy bridge
TREASURY_ADDRESS=0x... npm run deploy
```

## Next Steps

1. ✅ Configure treasury address in genesis
2. ✅ Initialize chain with native SRC token
3. ✅ Deploy bridge contract
4. ✅ Transfer SRC from treasury for distribution
5. ✅ Test bridge operations
6. ✅ Deploy to AWS mainnet

