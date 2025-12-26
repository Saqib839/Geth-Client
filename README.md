# SRC Chain - XDC Subnet Framework

This project uses the XDC Subnet Framework for blockchain deployment.

## Quick Start

1. **Start XDC Subnet Generator**:
   ```bash
   ./start_xdc.sh
   # or
   npm run xdc:start
   ```

2. **Access Deployment Wizard**:
   - Local: `http://localhost:5210`
   - Remote: Create SSH tunnel first:
     ```bash
     ssh -N -L localhost:5210:localhost:5210 user@server -i key
     ```

3. **Configure Your Subnet**:
   - Number of validators: 7
   - Number of RPC nodes: 3
   - Network parameters
   - Token configuration

4. **Deploy**:
   - Follow the wizard instructions
   - Generated files will be in `generated/` directory

## Documentation

For detailed XDC Subnet documentation, visit:
- [XDC Network Docs](https://docs.xdc.network)
- [Subnet Deployment Guide](https://docs.xdc.network/xdcchain/developers/xdposchain_privatenet/)

## Files

- `start_xdc.sh` - XDC Subnet generator launcher
- `generated/` - Generated configuration files (created by wizard)
- `contracts/` - Smart contracts
