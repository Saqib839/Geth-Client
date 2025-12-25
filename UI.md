# SRC Chain - Web UI Guide

## 🎨 Web-Based Management Interface

A beautiful, user-friendly web interface for managing your SRC Chain blockchain network.

---

## 🚀 Quick Start

### 1. Install Dependencies

```bash
npm install
```

### 2. Start the UI Server

```bash
npm run ui
```

The UI will be available at:
- **From VM**: `http://localhost:3000`
- **From Outside**: `http://<VM_IP>:3000`

To find your VM IP:
```bash
hostname -I
```

**Note**: Make sure port 3000 is open in your firewall/security group. See [UI_NETWORK.md](UI_NETWORK.md) for detailed network configuration.

---

## 📋 Features

### Dashboard Tab
- **Network Information**: Chain ID, RPC URL, Gas Price
- **Latest Block**: Block number, hash, timestamp, transactions
- **Container Status**: View all running containers
- **Account Balance**: Check any address balance

### Chain Control Tab
- **Start Chain**: Start all blockchain nodes
- **Stop Chain**: Stop all blockchain nodes
- **Connect Nodes**: Manually connect nodes as peers
- **Container Status**: Real-time container status

### Send Transaction Tab
- **Send Native SRC**: Send SRC tokens between addresses
- **Transaction Details**: View transaction hash, block number, gas used
- **Check Transaction**: Verify transaction status by hash
- **Multiple RPC Endpoints**: Choose from RPC node or validators

### Deploy Contract Tab
- **Deploy Smart Contracts**: Deploy compiled contracts
- **Constructor Arguments**: Pass constructor parameters
- **Deployment Info**: View contract address and deployment details

### Manage Nodes Tab
- **Add Validator Node**: Add new validator to network
- **Add RPC Node**: Add new RPC-only node
- **Auto Configuration**: Automatically configures IPs, ports, and network

---

## 🎯 Usage Examples

### Start Blockchain from UI

1. Open **http://localhost:3000**
2. Go to **Chain Control** tab
3. Click **▶ Start Chain**
4. Wait a few seconds
5. Click **🔗 Connect Nodes** to connect all nodes

### Send Transaction

1. Go to **Send Transaction** tab
2. Enter your private key (⚠️ never share this!)
3. Enter recipient address
4. Enter amount in SRC
5. Select RPC endpoint
6. Click **Send Transaction**
7. View transaction hash and confirmation

### Check Balance

1. Go to **Dashboard** tab
2. Enter address in "Account Balance" section
3. Click **Check**
4. View balance in SRC and Wei

### Deploy Contract

1. Compile your contract first:
   ```bash
   npm run compile
   ```

2. Go to **Deploy Contract** tab
3. Enter private key
4. Enter contract path (e.g., `contracts/MyContract.sol`)
5. Enter constructor arguments (optional, JSON array format)
6. Click **Deploy Contract**
7. View deployed contract address

### Add New Node

1. Go to **Manage Nodes** tab
2. Enter node name (e.g., `validator-3`)
3. Select node type (Validator or RPC)
4. If validator, enter validator address
5. Click **Add Node**
6. Start the new node:
   ```bash
   docker-compose up -d validator-3
   ```
7. Connect nodes from UI or run:
   ```bash
   npm run connect-nodes
   ```

---

## 🔧 Configuration

### Change UI Port

Set environment variable:

```bash
export UI_PORT=8080
npm run ui
```

Or edit `ui/server.js`:

```javascript
const PORT = process.env.UI_PORT || 3000;
```

### RPC Endpoints

Default RPC URLs (can be changed in `ui/server.js`):

- Validator-1: `http://localhost:8545`
- Validator-2: `http://localhost:8547`
- RPC Node: `http://localhost:8549`

---

## 🎨 UI Features

### Real-time Updates
- Status bar updates every 5 seconds
- Block number, peer count, and chain status auto-refresh

### Responsive Design
- Works on desktop, tablet, and mobile
- Clean, modern interface
- Easy-to-use tabs

### Error Handling
- Clear error messages
- Success/error indicators
- Loading states

---

## 🔒 Security Notes

⚠️ **Important Security Considerations**:

1. **Private Keys**: The UI stores private keys only in memory during transaction. Never expose the UI server to the public internet without authentication.

2. **Production Use**: For production, add authentication:
   - Use reverse proxy with basic auth (see PRODUCTION.md)
   - Implement JWT tokens
   - Use HTTPS only

3. **Network Access**: By default, the UI runs on `localhost:3000`. Don't expose this port publicly.

4. **RPC Endpoints**: Validator RPC endpoints should be internal-only in production.

---

## 🐛 Troubleshooting

### UI Won't Start

```bash
# Check if port 3000 is in use
lsof -i :3000

# Kill process if needed
kill -9 <PID>

# Or use different port
export UI_PORT=8080
npm run ui
```

### Can't Connect to Blockchain

1. Make sure blockchain is running:
   ```bash
   docker-compose ps
   ```

2. Check RPC endpoints are accessible:
   ```bash
   curl http://localhost:8549
   ```

3. Verify containers are running:
   - Check **Chain Control** tab in UI
   - Look for green "running" status

### Transactions Fail

1. Check account balance
2. Verify private key is correct
3. Ensure blockchain is running and synced
4. Check gas price in Dashboard

### Contract Deployment Fails

1. Make sure contract is compiled:
   ```bash
   npm run compile
   ```

2. Verify contract path is correct
3. Check constructor arguments format (must be valid JSON array)
4. Ensure you have enough balance for gas

---

## 📚 API Endpoints

The UI uses these API endpoints (all under `/api`):

- `GET /api/health` - Health check
- `GET /api/chain/status` - Container status
- `GET /api/chain/blocks` - Latest block info
- `POST /api/chain/start` - Start blockchain
- `POST /api/chain/stop` - Stop blockchain
- `POST /api/chain/connect` - Connect nodes
- `GET /api/network/info` - Network information
- `GET /api/network/peers` - Peer count
- `GET /api/account/balance/:address` - Get balance
- `POST /api/transaction/send` - Send transaction
- `GET /api/transaction/:hash` - Get transaction receipt
- `POST /api/contract/deploy` - Deploy contract
- `POST /api/node/add` - Add new node

---

## 🚀 Quick Commands

```bash
# Start UI
npm run ui

# Start UI on different port
UI_PORT=8080 npm run ui

# Start blockchain and UI
npm run start && npm run ui

# In separate terminals:
# Terminal 1: npm run start
# Terminal 2: npm run ui
```

---

## 📸 Screenshots

The UI includes:
- **Dashboard**: Network overview with real-time stats
- **Chain Control**: Start/stop and manage blockchain
- **Transaction**: Send SRC tokens easily
- **Contract**: Deploy smart contracts
- **Nodes**: Add and manage network nodes

---

## 🎉 Ready to Use!

1. **Start blockchain**: `npm run start`
2. **Start UI**: `npm run ui`
3. **Open browser**: http://localhost:3000
4. **Start managing**: Use the tabs to manage your blockchain!

---

**Enjoy your blockchain management UI!** 🚀

