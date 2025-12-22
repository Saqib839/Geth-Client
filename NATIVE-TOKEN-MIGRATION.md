# Native SRC Token Migration Summary

## ✅ Completed Changes

### 1. Updated Genesis Configuration

**File**: `config/genesis.json`

- ✅ Added 1 billion SRC allocation to treasury wallet
- ✅ Added comments documenting token configuration
- ✅ Maintained validator allocations (1M SRC each)
- ✅ Total supply: 1,000,000,000 SRC (1 billion)

**Key Changes**:
```json
{
  "alloc": {
    "0xTREASURY_WALLET_ADDRESS_PLACEHOLDER": {
      "balance": "1000000000000000000000000000",
      "comment": "Company Treasury - 1,000,000,000 SRC (1 billion) - Total Supply"
    }
  }
}
```

### 2. Created Native Token Bridge Contract

**File**: `contracts/SRCBridge.sol`

- ✅ New bridge contract for native SRC token
- ✅ Works with `msg.value` instead of ERC20
- ✅ Supports multiple target chains (XDC Mainnet, Ethereum, BSC, Polygon)
- ✅ Admin-controlled withdrawals
- ✅ Deposit tracking with unique IDs
- ✅ Emergency withdrawal function

**Key Features**:
- Native token deposits (no ERC20 needed)
- Lock/unlock mechanism
- Multi-chain support
- Admin controls

### 3. Updated Deployment Script

**File**: `scripts/deploy-contracts.js`

- ✅ Removed ERC20 token deployment
- ✅ Only deploys bridge contract
- ✅ Uses treasury address from environment
- ✅ Updated deployment info structure

**Changes**:
- No longer deploys `SRCToken.sol` contract
- Deploys only `SRCBridge.sol`
- Requires `TREASURY_ADDRESS` environment variable

### 4. Created Treasury Transfer Script

**File**: `scripts/transfer-from-treasury.js`

- ✅ Transfers native SRC from treasury wallet
- ✅ Validates balances before transfer
- ✅ Shows before/after balances
- ✅ Transaction confirmation

**Usage**:
```bash
TREASURY_PRIVATE_KEY=0x... \
RECIPIENT_ADDRESS=0x... \
AMOUNT=1000000 \
npm run transfer-from-treasury
```

### 5. Created Bridge Test Script

**File**: `scripts/test-bridge.js`

- ✅ Tests bridge contract functionality
- ✅ Checks bridge status
- ✅ Tests deposit functionality
- ✅ Verifies locked balances

**Usage**:
```bash
PRIVATE_KEY=0x... npm run test-bridge
```

### 6. Created Treasury Address Setup Script

**File**: `scripts/set-treasury-address.js`

- ✅ Updates genesis.json with actual treasury address
- ✅ Replaces placeholder address
- ✅ Validates address format
- ✅ Preserves balance allocation

**Usage**:
```bash
TREASURY_ADDRESS=0x... npm run set-treasury
```

### 7. Updated Package.json

**File**: `package.json`

Added new scripts:
- `set-treasury`: Set treasury address in genesis
- `transfer-from-treasury`: Transfer SRC from treasury
- `test-bridge`: Test bridge functionality

### 8. Created Documentation

**Files**:
- `NATIVE-TOKEN-SETUP.md`: Complete setup guide
- `NATIVE-TOKEN-MIGRATION.md`: This summary

## Migration Checklist

- [x] Update genesis.json with treasury allocation
- [x] Create native token bridge contract
- [x] Update deployment script
- [x] Create treasury transfer script
- [x] Create bridge test script
- [x] Create treasury setup script
- [x] Update package.json scripts
- [x] Create documentation

## Next Steps for User

1. **Set Treasury Address**:
   ```bash
   export TREASURY_ADDRESS=0xYourTreasuryWalletAddress
   npm run set-treasury
   ```

2. **Re-initialize Chain** (if already running):
   ```bash
   docker-compose down -v
   ./scripts/setup.sh
   ```

3. **Deploy Bridge Contract**:
   ```bash
   export TREASURY_ADDRESS=0xYourTreasuryWalletAddress
   export PRIVATE_KEY=0xYourDeployerPrivateKey
   npm run deploy
   ```

4. **Transfer SRC from Treasury**:
   ```bash
   export TREASURY_PRIVATE_KEY=0x...
   export RECIPIENT_ADDRESS=0x...
   export AMOUNT=1000000
   npm run transfer-from-treasury
   ```

5. **Test Bridge**:
   ```bash
   export PRIVATE_KEY=0x...
   npm run test-bridge
   ```

## Important Notes

⚠️ **Breaking Changes**:
- Old `SRCToken.sol` ERC20 contract is no longer used
- Old `MockBridge.sol` contract is replaced with `SRCBridge.sol`
- Deployment script now requires `TREASURY_ADDRESS` environment variable

✅ **Benefits**:
- Aligns with XDC Network recommendations
- Native token is more efficient (no contract calls for transfers)
- Simpler architecture (no ERC20 contract needed)
- Better gas efficiency

## File Structure

```
src-chain/
├── config/
│   └── genesis.json              # ✅ Updated with treasury allocation
├── contracts/
│   ├── SRCBridge.sol            # ✅ New native token bridge
│   ├── SRCToken.sol             # ⚠️  No longer used (kept for reference)
│   └── MockBridge.sol            # ⚠️  Replaced by SRCBridge.sol
├── scripts/
│   ├── deploy-contracts.js      # ✅ Updated for native token
│   ├── transfer-from-treasury.js # ✅ New
│   ├── test-bridge.js           # ✅ New
│   └── set-treasury-address.js  # ✅ New
├── NATIVE-TOKEN-SETUP.md        # ✅ New documentation
└── NATIVE-TOKEN-MIGRATION.md    # ✅ This file
```

## Token Configuration Summary

| Property | Value |
|----------|-------|
| Name | SRC |
| Symbol | SRC |
| Decimals | 18 |
| Total Supply | 1,000,000,000 SRC |
| Type | Native Token |
| Configuration | genesis.json |
| Treasury Allocation | 1,000,000,000 SRC (100%) |
| Validator Allocation | 1,000,000 SRC each |

## Bridge Contract Summary

| Property | Value |
|----------|-------|
| Contract | SRCBridge.sol |
| Token Type | Native SRC |
| Deposit Method | `deposit(targetChain)` with `msg.value` |
| Withdraw Method | Admin-only `withdraw()` |
| Target Chains | XDC Mainnet, Ethereum, BSC, Polygon |
| Lock Mechanism | Native token balance in contract |

