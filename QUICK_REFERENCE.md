# SRC Chain - Quick Reference

## 🚀 Getting Started

### Start Network (Development)

```bash
# Start all nodes
npm run start

# Connect nodes
npm run connect-nodes

# Check status
npm run status
```

### Start Network (Production)

```bash
# Start with production config
npm run start:prod

# Connect nodes
npm run connect-nodes
```

---

## 💸 Send Transactions

### Quick Send

```bash
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export TO_ADDRESS=0xRecipientAddress
export AMOUNT=10.5

npm run send-tx
```

### JavaScript Example

```javascript
const { ethers } = require("ethers");
const provider = new ethers.JsonRpcProvider("http://localhost:8549");
const wallet = new ethers.Wallet("0xYourPrivateKey", provider);

const tx = await wallet.sendTransaction({
    to: "0xRecipientAddress",
    value: ethers.parseEther("1.0")
});
await tx.wait();
```

---

## ➕ Add New Node

### Add Validator

```bash
npm run add-node validator-3 validator 0xValidatorAddress
docker-compose up -d validator-3
npm run connect-nodes
```

### Add RPC Node

```bash
npm run add-node rpc-node-2 rpc
docker-compose up -d rpc-node-2
npm run connect-nodes
```

---

## 📊 Monitor Network

### Check Status

```bash
# Container status
npm run status

# Test chain
npm run test-chain

# View logs
npm run logs
```

### Check Block Production

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
```

---

## 📦 Deploy Contracts

```bash
# Compile
npm run compile

# Deploy
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export CONTRACT_PATH=contracts/MyContract.sol
npm run deploy-contract
```

---

## 📚 Documentation

- **Setup**: `README.md`
- **Production**: `PRODUCTION.md`
- **Transactions**: `TRANSACTIONS.md`
- **API Examples**: `npm run api-examples`

---

## 🔗 RPC Endpoints

| Node | HTTP | WebSocket |
|------|------|-----------|
| Validator-1 | http://localhost:8545 | ws://localhost:8546 |
| Validator-2 | http://localhost:8547 | ws://localhost:8548 |
| RPC Node | http://localhost:8549 | ws://localhost:8550 |

**Chain ID**: 2024

---

## 🛠️ Common Commands

```bash
# Start
npm run start

# Stop
npm run stop

# Logs
npm run logs

# Status
npm run status

# Test
npm run test-chain

# Connect nodes
npm run connect-nodes

# Add node
npm run add-node <name> <type> [address]

# Send transaction
npm run send-tx

# Deploy contract
npm run deploy-contract
```

---

## 🔐 Security Notes

- **Development**: Uses `docker-compose.yml` (less secure)
- **Production**: Use `docker-compose.prod.yml` (secure)
- **Never expose private keys** in code
- **Use HTTPS** for RPC in production
- **Set up authentication** for public RPC

See `PRODUCTION.md` for full security guide.

