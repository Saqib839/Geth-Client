# SRC Chain - Transaction Guide

Quick reference for sending transactions and interacting with SRC Chain.

## 🚀 Quick Start

### Send Native SRC Token

```bash
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export TO_ADDRESS=0xRecipientAddress
export AMOUNT=10.5

npm run send-tx
```

### View API Examples

```bash
npm run api-examples
```

---

## 📝 Transaction Methods

### Method 1: Using Script (Recommended)

```bash
# Set environment variables
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export TO_ADDRESS=0x72617972142c685419F024032f55dD411247EF7a
export AMOUNT=1.0

# Send transaction
npm run send-tx
```

### Method 2: Using JavaScript (ethers.js)

```javascript
const { ethers } = require("ethers");

async function sendTransaction() {
    // Connect to RPC node
    const provider = new ethers.JsonRpcProvider("http://localhost:8549");
    
    // Create wallet from private key
    const wallet = new ethers.Wallet("0xYourPrivateKey", provider);
    
    // Send transaction
    const tx = await wallet.sendTransaction({
        to: "0xRecipientAddress",
        value: ethers.parseEther("1.0") // 1.0 SRC
    });
    
    console.log("Transaction hash:", tx.hash);
    
    // Wait for confirmation
    const receipt = await tx.wait();
    console.log("Confirmed in block:", receipt.blockNumber);
}

sendTransaction();
```

### Method 3: Using cURL (JSON-RPC)

```bash
# First, unlock account (development only - not recommended for production)
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"personal_unlockAccount",
    "params":["0xYourAddress", "password", 0],
    "id":1
  }'

# Send transaction
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_sendTransaction",
    "params":[{
      "from":"0xYourAddress",
      "to":"0xRecipientAddress",
      "value":"0xDE0B6B3A7640000"
    }],
    "id":1
  }'
```

---

## 💰 Get Account Balance

### Using Script

```javascript
const { ethers } = require("ethers");

const provider = new ethers.JsonRpcProvider("http://localhost:8549");
const balance = await provider.getBalance("0xAddress");
console.log("Balance:", ethers.formatEther(balance), "SRC");
```

### Using cURL

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_getBalance",
    "params":["0xAddress", "latest"],
    "id":1
  }'
```

---

## 📦 Deploy Smart Contract

### Step 1: Compile Contract

```bash
npm run compile
```

### Step 2: Deploy

```bash
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export CONTRACT_PATH=contracts/MyContract.sol
export CONSTRUCTOR_ARGS='["arg1", "arg2"]'  # Optional

npm run deploy-contract
```

### Step 3: Interact with Contract

```javascript
const { ethers } = require("ethers");

const provider = new ethers.JsonRpcProvider("http://localhost:8549");
const wallet = new ethers.Wallet("0xYourPrivateKey", provider);

// Load contract
const contractAddress = "0xDeployedContractAddress";
const abi = [/* contract ABI */];
const contract = new ethers.Contract(contractAddress, abi, wallet);

// Call view function
const value = await contract.getSomeValue();
console.log("Value:", value.toString());

// Call write function
const tx = await contract.setSomeValue(123);
await tx.wait();
console.log("Transaction confirmed");
```

---

## 🔍 Check Transaction Status

### Get Transaction Receipt

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_getTransactionReceipt",
    "params":["0xTransactionHash"],
    "id":1
  }'
```

### Get Transaction by Hash

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_getTransactionByHash",
    "params":["0xTransactionHash"],
    "id":1
  }'
```

---

## 📊 Common Operations

### Get Latest Block

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
```

### Get Block by Number

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_getBlockByNumber",
    "params":["latest", true],
    "id":1
  }'
```

### Estimate Gas

```javascript
const gasEstimate = await provider.estimateGas({
    to: "0xRecipientAddress",
    value: ethers.parseEther("1.0")
});
console.log("Estimated gas:", gasEstimate.toString());
```

### Get Transaction Count (Nonce)

```javascript
const nonce = await provider.getTransactionCount("0xAddress");
console.log("Nonce:", nonce);
```

---

## 🔐 Security Best Practices

1. **Never expose private keys** in code or environment variables in production
2. **Use hardware wallets** or key management services for production
3. **Use environment variables** for sensitive data:
   ```bash
   export PRIVATE_KEY=$(cat ~/.secure/private_key)
   ```
4. **Use HTTPS** for RPC endpoints in production
5. **Implement rate limiting** on public RPC endpoints
6. **Use authentication** for RPC access (see PRODUCTION.md)

---

## 📚 Additional Resources

- See `PRODUCTION.md` for production deployment
- See `scripts/api-examples.js` for more examples
- See `README.md` for setup instructions

---

## 🆘 Troubleshooting

### Transaction Stuck

```bash
# Check pending transactions
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"txpool_content","params":[],"id":1}'
```

### Insufficient Balance

```bash
# Check balance first
npm run api-examples
```

### Wrong Chain ID

```bash
# Verify chain ID
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}'
# Should return: {"result":"0x7e8"} (2024 in hex)
```

