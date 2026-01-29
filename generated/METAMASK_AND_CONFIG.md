# MetaMask Setup & Configuration Guide

## 🦊 MetaMask Setup

### RPC Endpoints for MetaMask

**Your Server IP**: Check with `curl ifconfig.me` or use your server's public IP

#### Option 1: Local Access (if on server)
- **RPC URL**: `http://localhost:8545`
- **Chain ID**: `63182`
- **Currency Symbol**: `SDC` (or `XDC`)

#### Option 2: Remote Access (from your machine)
- **RPC URL**: `http://YOUR_SERVER_IP:8545`
- **Chain ID**: `63182`
- **Currency Symbol**: `SDC` (or `XDC`)

#### Alternative RPC Endpoints (Load Balancing)
You can use any of the 7 validator endpoints:
- `http://YOUR_SERVER_IP:8545` (subnet1)
- `http://YOUR_SERVER_IP:8546` (subnet2)
- `http://YOUR_SERVER_IP:8547` (subnet3)
- `http://YOUR_SERVER_IP:8548` (subnet4)
- `http://YOUR_SERVER_IP:8549` (subnet5)
- `http://YOUR_SERVER_IP:8550` (subnet6)
- `http://YOUR_SERVER_IP:8551` (subnet7)

### How to Add to MetaMask

1. Open MetaMask extension
2. Click network dropdown (top of MetaMask)
3. Click "Add Network" → "Add a network manually"
4. Enter the following:
   - **Network Name**: `SRC Chain` (or your preferred name)
   - **RPC URL**: `http://YOUR_SERVER_IP:8545`
   - **Chain ID**: `63182`
   - **Currency Symbol**: `SDC` (or `XDC`)
   - **Block Explorer URL**: (Leave blank or add your explorer)

5. Click "Save"

### Making Transactions

After adding the network:
1. Import an account with funds (from `keys.json` or use faucet)
2. Send transactions normally through MetaMask
3. Gas fees are typically very low on XDC Subnet

⚠️ **Security Note**: For production, use HTTPS and secure your RPC endpoints!

---

## ⚙️ Configuration Locations

### 1. Chain ID

**Location**: `genesis.json` and `genesis_input.yml`

**Current Value**: `63182`

**To Change**:
```bash
# Edit genesis_input.yml (recommended - regenerate via wizard)
chainid: 63182

# OR edit genesis.json directly
{
  "config": {
    "chainId": 63182
  }
}
```

**After changing**: Restart network
```bash
cd generated
sudo docker-compose down
sudo docker-compose up -d
```

### 2. Gas Token & Gas Fee

**Location**: `genesis.json`

**Current Gas Limit**: `0x47b760` (4,700,000 gas per block)

**To Change Gas Limit**:
```json
{
  "config": {
    "gasLimit": "0x47b760"  // Change this value (hex format)
  }
}
```

**Gas Price**: In XDC Subnet, gas prices are determined by network consensus and are typically very low (often near zero).

**Token Symbol**: Set in `genesis.json`:
```json
{
  "config": {
    "XDPoS": {
      "denom": "sdc"  // Token symbol (lowercase)
    }
  }
}
```

### 3. Total Supply & Treasury Wallet

**Location**: `genesis.json` → `alloc` section

**Current Treasury Address**: `0xae9da1d02c68205e26a30d4d4bfb4c71e7cd484d`

**To Change Treasury/Total Supply**:
```json
{
  "alloc": {
    "0xYOUR_TREASURY_ADDRESS": {
      "balance": "0x200000000000000000000000000000000000000000000000000000000000000",  // Total supply in wei (hex)
      "comment": "Treasury wallet"
    }
  }
}
```

**To calculate total supply**:
- 1 token = 1e18 wei
- Example: 1,000,000,000 tokens = `0x33b2e3c9fd0803ce8000000` (hex)

**Foundation Wallet**: Also set in `genesis.json`:
```json
{
  "config": {
    "XDPoS": {
      "foudationWalletAddr": "0xae9da1d02c68205e26a30d4d4bfb4c71e7cd484d"
    }
  }
}
```

### 4. Network Name

**Location**: `genesis.json` and `genesis_input.yml`

**Current Value**: `srcchain`

**To Change**:
```yaml
# genesis_input.yml
name: srcchain
```

Or in `genesis.json`:
```json
{
  "config": {
    "XDPoS": {
      "networkName": "srcchain"
    }
  }
}
```

---

## 📝 Quick Reference

### Current Configuration

- **Chain ID**: `63182`
- **Network Name**: `srcchain`
- **Token Symbol**: `SDC`
- **Gas Limit**: `4,700,000` per block
- **Treasury Address**: `0xae9da1d02c68205e26a30d4d4bfb4c71e7cd484d`
- **Foundation Wallet**: `0xae9da1d02c68205e26a30d4d4bfb4c71e7cd484d`

### Files to Edit

1. **Chain ID**: `genesis_input.yml` (line 12) or `genesis.json` (line 3)
2. **Gas Limit**: `genesis.json` (line 45)
3. **Token Symbol**: `genesis.json` (line 12, `denom`)
4. **Treasury/Total Supply**: `genesis.json` (line 49, `alloc` section)
5. **Network Name**: `genesis_input.yml` (line 1) or `genesis.json` (line 11)

---

## 🔄 How to Apply Changes

### Method 1: Regenerate via Wizard (Recommended)

1. Access wizard: `http://localhost:5210`
2. Go to "Configuration" tab
3. Modify settings
4. Regenerate configuration
5. Restart network:
   ```bash
   cd generated
   sudo docker-compose down
   sudo docker-compose up -d
   ```

### Method 2: Manual Edit

1. Edit `genesis.json` or `genesis_input.yml`
2. Restart network:
   ```bash
   cd generated
   sudo docker-compose down
   sudo docker-compose up -d
   ```

⚠️ **Warning**: Changing `genesis.json` requires restarting all nodes and may reset the chain if nodes have already started!

---

## 🔐 Security Notes

1. **RPC Endpoints**: For production, use HTTPS and implement authentication
2. **Firewall**: Ensure ports 8545-8551 are properly secured
3. **Private Keys**: Never expose private keys from `keys.json`
4. **Treasury Wallet**: Secure the treasury wallet private key

---

## 📞 Support

For detailed XDC Subnet documentation:
- [XDC Network Docs](https://docs.xdc.network)
- [Subnet Deployment Guide](https://docs.xdc.network/xdcchain/developers/xdposchain_privatenet/)

