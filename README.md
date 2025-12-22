# SRC Chain Setup & Network Architecture

This directory contains the setup for SRC Chain, a blockchain network configured with validators, nodes, and native SRC token as the gas token.

## Overview

This implementation sets up SRC Chain using Ethereum's Geth client configured for private network operation. The setup includes:

- **2 Validator Nodes**: Mining/validating blocks
- **1 RPC Node**: Providing read-only access to the blockchain
- **SRC Token**: ERC20 gas token with role-based access control
- **Mock Bridge**: Bridge contract for cross-chain operations

## Network Parameters

- **Chain ID**: 2024
- **Consensus**: Clique (Proof of Authority)
- **Block Time**: 5 seconds
- **Gas Limit**: 134,217,728 (0x8000000)
- **Network ID**: 2024

## Prerequisites

- Docker (version 20.10.25 or later)
- Docker Compose (version 2.12.2 or later)
- Node.js (v16 or later) - for contract deployment scripts
- Solidity compiler (solc) or Hardhat - for compiling contracts

## Quick Start

### 1. Initialize and Start the Network

```bash
# Make setup script executable
chmod +x scripts/setup.sh

# Run setup script
./scripts/setup.sh
```

The setup script will:
- Initialize validator accounts
- Start all nodes using Docker Compose
- Verify that nodes are running

### 2. Verify Network Status

```bash
# Check running containers
docker-compose ps

# View logs
docker-compose logs -f validator-1

# Check if nodes are syncing
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
```

### 3. Deploy Contracts

First, compile the contracts:

```bash
# Using Hardhat (if installed)
npx hardhat compile

# Or using solc directly
solc --abi --bin contracts/SRCToken.sol -o build/
```

Then deploy:

```bash
# Set environment variables
export RPC_URL=http://localhost:8545
export PRIVATE_KEY=your_private_key_here

# Run deployment script
node scripts/deploy-contracts.js
```

## Network Endpoints

- **Validator-1 RPC**: `http://localhost:8545`
- **Validator-1 WebSocket**: `ws://localhost:8546`
- **Validator-2 RPC**: `http://localhost:8547`
- **Validator-2 WebSocket**: `ws://localhost:8548`
- **RPC Node**: `http://localhost:8549`
- **RPC Node WebSocket**: `ws://localhost:8550`

## Validator Setup

### Validator Configuration

The network uses Clique consensus with the following validators:

1. **Validator-1** (Node 1)
   - Address: `0x0000000000000000000000000000000000000001`
   - Mining: Enabled
   - Port: 30303

2. **Validator-2** (Node 2)
   - Address: `0x0000000000000000000000000000000000000002`
   - Mining: Enabled
   - Port: 30304

### Adding Validators

To add more validators:

1. Update `docker-compose.yml` to add a new validator service
2. Initialize the validator account:
   ```bash
   docker run --rm -v $(pwd)/validator3-data:/data \
     ethereum/client-go:latest \
     account new --datadir /data
   ```
3. Update the genesis.json to include the new validator in the clique signers
4. Restart the network

## SRC Token

The SRC Token is an ERC20 token with the following features:

- **Roles**:
  - Admin: Can grant/revoke roles and mint tokens
  - Gas Fee Collector: Can collect gas fees from users
  - Liquidity Pool: Can add liquidity to boost pools
  - Bridge Contract: Can lock/unlock tokens for bridging

- **Functions**:
  - Standard ERC20 functions (transfer, approve, etc.)
  - `collectGasFee()`: Collect gas fees
  - `addLiquidity()`: Add to liquidity pool
  - `bridgeDeposit()`: Lock tokens for bridging
  - `bridgeWithdraw()`: Release tokens from bridge
  - `mint()`: Mint new tokens (admin only)
  - `burn()`: Burn tokens

## Mock Bridge

The Mock Bridge contract enables cross-chain operations:

- **Deposit**: Lock tokens on the subnet to bridge to XDC Mainnet or Ethereum
- **Withdraw**: Release tokens from another chain (mock implementation)
- **Target Chains**: XDC Mainnet, Ethereum

### Bridge Usage Example

```solidity
// Deposit tokens to bridge to XDC Mainnet
bridge.deposit(amount, MockBridge.TargetChain.XDC_MAINNET);

// Withdraw tokens from another chain (admin only)
bridge.withdraw(recipient, amount, MockBridge.TargetChain.ETHEREUM, depositId);
```

## Testing the Network

### Check Block Production

```bash
# Get latest block number
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'

# Get block details
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["latest",true],"id":1}'
```

### Send a Test Transaction

```bash
# Unlock account (if needed)
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"personal_unlockAccount","params":["0x0000000000000000000000000000000000000001","password123",0],"id":1}'

# Send transaction
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc":"2.0",
    "method":"eth_sendTransaction",
    "params":[{
      "from":"0x0000000000000000000000000000000000000001",
      "to":"0x0000000000000000000000000000000000000002",
      "value":"0x1000000000000000000"
    }],
    "id":1
  }'
```

## Monitoring

### View Logs

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f validator-1
docker-compose logs -f validator-2
docker-compose logs -f rpc-node
```

### Check Node Status

```bash
# Get peer count
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"net_peerCount","params":[],"id":1}'

# Get node info
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}'
```

## Stopping the Network

```bash
# Stop all services
docker-compose down

# Stop and remove volumes (WARNING: This deletes all blockchain data)
docker-compose down -v
```

## Troubleshooting

### Nodes not connecting

1. Check if all containers are running: `docker-compose ps`
2. Verify network configuration in `docker-compose.yml`
3. Check logs for connection errors: `docker-compose logs validator-1`

### Genesis file issues

1. Ensure `config/genesis.json` is valid JSON
2. Verify chain ID matches across all configurations
3. Re-initialize nodes if genesis file changed

### Port conflicts

If ports are already in use, update the port mappings in `docker-compose.yml`:

```yaml
ports:
  - "8546:8545"  # Change 8546 to an available port
```

## File Structure

```
task-1-chain-setup/
├── docker-compose.yml          # Docker Compose configuration
├── config/
│   ├── genesis.json            # Genesis block configuration
│   └── password.txt            # Password for validator accounts
├── contracts/
│   ├── SRCToken.sol            # SRC Token ERC20 contract
│   └── MockBridge.sol          # Mock bridge contract
├── scripts/
│   ├── setup.sh                # Network setup script
│   └── deploy-contracts.js     # Contract deployment script
└── README.md                   # This file
```

## Next Steps

After setting up the chain:

1. Deploy the SRC Token contract
2. Deploy the Mock Bridge contract
3. Configure roles and permissions
4. Test token transfers and bridge operations
5. Proceed to Task 2: Smart Contract Layer

## Notes

- This is a development/testnet setup. For production, additional security measures are required.
- The mock bridge is a simplified implementation. A production bridge would require:
  - Relayer infrastructure
  - Merkle proof verification
  - Multi-signature wallets
  - Oracle integration for cross-chain verification

## References

- [XDC Network Documentation](https://xdc.org)
- [Ethereum Geth Documentation](https://geth.ethereum.org/docs)
- [Docker Compose Documentation](https://docs.docker.com/compose/)

