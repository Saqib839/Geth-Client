# XDC Subnet Configuration Guide

## Where to Change Settings

### 1. Chain ID

**Location**: `genesis.json`

Look for:
```json
{
  "config": {
    "chainId": <YOUR_CHAIN_ID>
  }
}
```

**Also check**: `genesis_input.yml` - This is the input file used to generate genesis.json

### 2. Gas Token & Gas Fee

**Location**: `genesis.json`

Gas settings are in the config section:
```json
{
  "config": {
    "gasLimit": "0x8000000",  // Gas limit per block
    // Gas price is determined by network consensus
  }
}
```

**Note**: In XDC Subnet, gas fees are typically very low or zero for validators.

### 3. Total Supply & Treasury Wallet

**Location**: `genesis.json`

Look for the `alloc` section:
```json
{
  "alloc": {
    "0xTREASURY_ADDRESS": {
      "balance": "1000000000000000000000000000",  // Total supply in wei
      "comment": "Treasury wallet"
    }
  }
}
```

### 4. Token Configuration

**Location**: `genesis_input.yml` (input file) or `genesis.json` (generated)

Token name and symbol are typically set in:
- Genesis configuration
- Or via smart contracts

## How to Modify

### Option 1: Regenerate via Wizard (Recommended)

1. Access the wizard: `http://localhost:5210`
2. Go to "Configuration" tab
3. Modify settings
4. Regenerate configuration

### Option 2: Manual Edit

1. **For Chain ID**: Edit `genesis.json` → `config.chainId`
2. **For Treasury**: Edit `genesis.json` → `alloc` section
3. **For Gas**: Edit `genesis.json` → `config.gasLimit`
4. **After changes**: Restart the network:
   ```bash
   cd generated
   sudo docker-compose down
   sudo docker-compose up -d
   ```

⚠️ **Warning**: Changing genesis.json requires restarting all nodes and may cause chain reset!
