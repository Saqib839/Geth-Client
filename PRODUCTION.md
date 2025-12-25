# SRC Chain - Production Deployment Guide

## 🚀 Production-Ready Setup

This guide covers deploying SRC Chain in a production environment with security, monitoring, and scalability considerations.

---

## 📋 Table of Contents

1. [Security Configuration](#security-configuration)
2. [Production Deployment](#production-deployment)
3. [Adding New Nodes](#adding-new-nodes)
4. [Transaction Examples](#transaction-examples)
5. [Monitoring & Maintenance](#monitoring--maintenance)
6. [Backup & Recovery](#backup--recovery)
7. [API Documentation](#api-documentation)

---

## 🔒 Security Configuration

### 1. Secure RPC Endpoints

**Production docker-compose** (`docker-compose.prod.yml`) includes:
- ✅ Validator RPC endpoints restricted to internal network
- ✅ Public RPC node behind reverse proxy with authentication
- ✅ Removed `--allow-insecure-unlock` flag
- ✅ CORS and vhost restrictions
- ✅ Resource limits and health checks

### 2. Environment Variables

Create `.env.production`:

```bash
# Allowed CORS domains (comma-separated)
ALLOWED_CORS_DOMAINS=https://yourdomain.com,https://app.yourdomain.com

# Allowed virtual hosts
ALLOWED_VHOSTS=yourdomain.com,app.yourdomain.com

# WebSocket origins
ALLOWED_WS_ORIGINS=https://yourdomain.com
```

### 3. Secure Private Keys

**⚠️ IMPORTANT**: Never store private keys in plain text in production.

**Options**:
1. **Hardware Wallets**: Use hardware wallets for validator keys
2. **Key Management Services**: Use AWS KMS, HashiCorp Vault, etc.
3. **External Signing**: Use external signer (e.g., `clef`)

**Example with external signer**:
```bash
# Start clef for key management
docker run -d --name geth-clef \
  -v ./clef-data:/app/data \
  ethereum/client-go:alltools-v1.13.5 \
  clef --keystore /app/data/keystore
```

### 4. Password Security

Change default passwords:

```bash
# Generate secure password
openssl rand -base64 32 > config/password.txt
chmod 600 config/password.txt
```

---

## 🏗️ Production Deployment

### Step 1: Use Production Docker Compose

```bash
# Use production configuration
docker-compose -f docker-compose.prod.yml up -d

# Or create symlink
ln -s docker-compose.prod.yml docker-compose.yml
```

### Step 2: Set Up Reverse Proxy (Nginx)

Create `/etc/nginx/sites-available/src-chain`:

```nginx
# RPC Node - Public Access with Authentication
server {
    listen 443 ssl http2;
    server_name rpc.yourdomain.com;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    # Basic Authentication
    auth_basic "SRC Chain RPC";
    auth_basic_user_file /etc/nginx/.htpasswd;

    location / {
        proxy_pass http://localhost:8549;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        
        # Rate limiting
        limit_req zone=rpc_limit burst=20 nodelay;
    }

    # WebSocket support
    location /ws {
        proxy_pass http://localhost:8550;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

Create password file:
```bash
htpasswd -c /etc/nginx/.htpasswd username
```

### Step 3: Firewall Configuration

```bash
# Allow only necessary ports
sudo ufw allow 30303/tcp  # P2P (validators)
sudo ufw allow 30304/tcp  # P2P (validator-2)
sudo ufw allow 443/tcp    # HTTPS (RPC via reverse proxy)
sudo ufw deny 8545/tcp   # Block direct RPC access
sudo ufw deny 8547/tcp   # Block direct RPC access
```

### Step 4: Start Network

```bash
# Start in production mode
docker-compose -f docker-compose.prod.yml up -d

# Connect nodes
./scripts/connect-validators.sh

# Verify
docker-compose ps
```

---

## ➕ Adding New Nodes

### Add Validator Node

```bash
# Add new validator
./scripts/add-node.sh validator-3 validator 0xYourValidatorAddress

# Start the node
docker-compose up -d validator-3

# Connect to network
./scripts/connect-validators.sh
```

### Add RPC Node

```bash
# Add new RPC node
./scripts/add-node.sh rpc-node-2 rpc

# Start the node
docker-compose up -d rpc-node-2

# Connect to network
./scripts/connect-validators.sh
```

### Update Static Nodes

After adding nodes, update `config/static-nodes.json`:

```bash
# Get enode of new node
curl -X POST http://localhost:NEW_HTTP_PORT \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}'

# Add to static-nodes.json
# Copy enode and update IP address
```

---

## 💸 Transaction Examples

### 1. Send Native SRC Token

```bash
# Set environment variables
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export TO_ADDRESS=0xRecipientAddress
export AMOUNT=10.5

# Send transaction
node scripts/send-transaction.js
```

### 2. Send Transaction (JavaScript)

```javascript
const { ethers } = require("ethers");

async function sendTransaction() {
    const provider = new ethers.JsonRpcProvider("http://localhost:8549");
    const wallet = new ethers.Wallet("0xYourPrivateKey", provider);
    
    const tx = await wallet.sendTransaction({
        to: "0xRecipientAddress",
        value: ethers.parseEther("10.5") // 10.5 SRC
    });
    
    console.log("Transaction hash:", tx.hash);
    
    const receipt = await tx.wait();
    console.log("Confirmed in block:", receipt.blockNumber);
}

sendTransaction();
```

### 3. Deploy Smart Contract

```bash
# Compile contract first
npm run compile

# Deploy
export RPC_URL=http://localhost:8549
export PRIVATE_KEY=0xYourPrivateKey
export CONTRACT_PATH=contracts/MyContract.sol
export CONSTRUCTOR_ARGS='["arg1", "arg2"]'  # Optional

node scripts/deploy-smart-contract.js
```

### 4. Interact with Contract

```javascript
const { ethers } = require("ethers");

async function interactWithContract() {
    const provider = new ethers.JsonRpcProvider("http://localhost:8549");
    const wallet = new ethers.Wallet("0xYourPrivateKey", provider);
    
    // Load contract
    const contractAddress = "0xContractAddress";
    const abi = [/* contract ABI */];
    const contract = new ethers.Contract(contractAddress, abi, wallet);
    
    // Call view function
    const value = await contract.getSomeValue();
    console.log("Value:", value.toString());
    
    // Call write function
    const tx = await contract.setSomeValue(123);
    await tx.wait();
    console.log("Transaction confirmed");
}

interactWithContract();
```

---

## 📊 Monitoring & Maintenance

### 1. Health Checks

```bash
# Check all nodes
docker-compose ps

# Check specific node health
docker inspect src-chain-validator-1 | grep -A 10 Health
```

### 2. Monitor Block Production

```bash
# Watch block numbers
watch -n 5 'curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"eth_blockNumber\",\"params\":[],\"id\":1}"'
```

### 3. Check Node Sync Status

```bash
# Run test script
npm run test-chain

# Or manually check
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_syncing","params":[],"id":1}'
```

### 4. View Logs

```bash
# All nodes
docker-compose logs -f

# Specific node
docker-compose logs -f validator-1

# Last 100 lines
docker-compose logs --tail=100 validator-1
```

### 5. Resource Monitoring

```bash
# Container resource usage
docker stats

# Disk usage
du -sh validator1-data validator2-data rpc-node-data
```

---

## 💾 Backup & Recovery

### 1. Backup Node Data

```bash
# Create backup script
cat > scripts/backup.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="./backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"

# Stop nodes (optional, for consistent backup)
docker-compose stop

# Backup data directories
tar -czf "$BACKUP_DIR/validator1-data.tar.gz" validator1-data/
tar -czf "$BACKUP_DIR/validator2-data.tar.gz" validator2-data/
tar -czf "$BACKUP_DIR/rpc-node-data.tar.gz" rpc-node-data/

# Backup config
cp -r config "$BACKUP_DIR/"

# Restart nodes
docker-compose start

echo "Backup completed: $BACKUP_DIR"
EOF

chmod +x scripts/backup.sh
```

### 2. Restore from Backup

```bash
# Stop nodes
docker-compose down

# Restore data
tar -xzf backups/YYYYMMDD_HHMMSS/validator1-data.tar.gz
tar -xzf backups/YYYYMMDD_HHMMSS/validator2-data.tar.gz
tar -xzf backups/YYYYMMDD_HHMMSS/rpc-node-data.tar.gz

# Restore config
cp -r backups/YYYYMMDD_HHMMSS/config/* config/

# Start nodes
docker-compose up -d
```

### 3. Automated Backups

Add to crontab:

```bash
# Daily backup at 2 AM
0 2 * * * cd /path/to/src-chain && ./scripts/backup.sh
```

---

## 📡 API Documentation

### JSON-RPC Endpoints

**Base URL**: `http://localhost:8549` (RPC node)  
**Chain ID**: `2024`

### Common Methods

#### 1. Get Chain ID

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}'
```

#### 2. Get Block Number

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
```

#### 3. Get Balance

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_getBalance","params":["0xAddress","latest"],"id":1}'
```

#### 4. Send Transaction

```bash
# First unlock account (development only)
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"personal_unlockAccount","params":["0xAddress","password",0],"id":1}'

# Send transaction
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_sendTransaction",
    "params":[{
      "from":"0xFromAddress",
      "to":"0xToAddress",
      "value":"0xDE0B6B3A7640000"
    }],
    "id":1
  }'
```

#### 5. Get Transaction Receipt

```bash
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_getTransactionReceipt","params":["0xTxHash"],"id":1}'
```

### WebSocket API

```javascript
const WebSocket = require('ws');

const ws = new WebSocket('ws://localhost:8550');

ws.on('open', () => {
    // Subscribe to new blocks
    ws.send(JSON.stringify({
        jsonrpc: "2.0",
        id: 1,
        method: "eth_subscribe",
        params: ["newHeads"]
    }));
});

ws.on('message', (data) => {
    const message = JSON.parse(data);
    console.log('New block:', message);
});
```

---

## 🔧 Troubleshooting

### Node Not Syncing

```bash
# Check peer connections
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}'

# Reconnect nodes
./scripts/connect-validators.sh
```

### High Memory Usage

```bash
# Check memory
docker stats

# Restart node
docker-compose restart validator-1
```

### Transaction Stuck

```bash
# Check pending transactions
curl -X POST http://localhost:8549 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"txpool_content","params":[],"id":1}'
```

---

## 📚 Additional Resources

- [Geth Documentation](https://geth.ethereum.org/docs)
- [Ethereum JSON-RPC API](https://ethereum.org/en/developers/docs/apis/json-rpc/)
- [Web3.js Documentation](https://web3js.readthedocs.io/)
- [Ethers.js Documentation](https://docs.ethers.io/)

---

## ✅ Production Checklist

- [ ] Use `docker-compose.prod.yml` configuration
- [ ] Change default passwords
- [ ] Set up reverse proxy with authentication
- [ ] Configure firewall rules
- [ ] Set up monitoring and alerts
- [ ] Configure automated backups
- [ ] Test disaster recovery procedures
- [ ] Document node management procedures
- [ ] Set up log aggregation
- [ ] Configure resource limits
- [ ] Review and update security settings

---

**Ready for Production!** 🚀

