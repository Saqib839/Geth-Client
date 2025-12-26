# XDC Subnet Deployment Guide

## Configuration Generated Successfully! ✓

Your XDC Subnet configuration has been generated in the `generated/` directory.

## Generated Files

- **docker-compose.yml** - Main deployment configuration
- **genesis.json** - Genesis block configuration
- **keys.json** - Validator keys
- **subnet1.env through subnet7.env** - Environment files for each validator
- **common.env** - Common environment variables
- **scripts/** - Helper scripts for deployment and management

## Deployment Steps

### Step 1: Navigate to Generated Directory

```bash
cd generated
```

### Step 2: Start the Network

```bash
# Start all nodes
sudo docker-compose up -d

# Or start in foreground to see logs
sudo docker-compose up
```

### Step 3: Verify Deployment

```bash
# Check container status
sudo docker-compose ps

# Check if nodes are mining
./scripts/check-mining.sh

# Check peer connections
./scripts/check-peer.sh
```

### Step 4: Access RPC Endpoints

After deployment, you can access RPC endpoints. Check the docker-compose.yml for port mappings.

## Management Commands

### Start Network
```bash
cd generated
sudo docker-compose up -d
```

### Stop Network
```bash
cd generated
sudo docker-compose down
```

### View Logs
```bash
cd generated
sudo docker-compose logs -f
```

### View Specific Node Logs
```bash
cd generated
sudo docker-compose logs -f subnet1  # or subnet2, subnet3, etc.
```

### Restart Network
```bash
cd generated
sudo docker-compose restart
```

## Helper Scripts

All scripts are in `generated/scripts/`:

- **check-mining.sh** - Check if nodes are mining blocks
- **check-peer.sh** - Check peer connections between nodes
- **add-node.sh** - Add a new node to the network
- **faucet.sh** - Request test tokens from faucet
- **faucet-server.sh** - Start faucet server (if configured)

## Next Steps

1. **Deploy the network** using docker-compose
2. **Verify all nodes are running** and connected
3. **Check mining status** to ensure blocks are being produced
4. **Access RPC endpoints** for your applications
5. **Deploy contracts** using the RPC endpoints

## Troubleshooting

### Nodes not starting
- Check Docker daemon is running: `sudo systemctl status docker`
- Check port conflicts: `sudo netstat -tulpn | grep LISTEN`
- View logs: `sudo docker-compose logs`

### Nodes not mining
- Run: `./scripts/check-mining.sh`
- Check genesis.json configuration
- Verify validator keys in keys.json

### Nodes not connecting
- Run: `./scripts/check-peer.sh`
- Check network configuration in docker-compose.yml
- Verify all nodes are on the same Docker network

## Documentation

For more information, visit:
- [XDC Network Documentation](https://docs.xdc.network)
- [XDC Subnet Guide](https://docs.xdc.network/xdcchain/developers/xdposchain_privatenet/)

