# XDC Subnet Deployment - Success! ✓

## Deployment Complete

Your XDC Subnet with 7 validators has been successfully deployed!

## Running Services

- **7 Validator Nodes** (subnet1-7)
- **Bootnode** - Network discovery
- **Relayer** - Cross-chain communication
- **Stats Service** - Network statistics
- **Frontend** - Web interface

## RPC Endpoints

- Subnet1: `http://localhost:8545`
- Subnet2: `http://localhost:8546`
- Subnet3: `http://localhost:8547`
- Subnet4: `http://localhost:8548`
- Subnet5: `http://localhost:8549`
- Subnet6: `http://localhost:8550`
- Subnet7: `http://localhost:8551`

## Web Interfaces

- **Frontend**: http://localhost:5214
- **Stats Dashboard**: http://localhost:5213
- **Relayer**: http://localhost:5215

## Management Commands

All commands should be run from the `generated/` directory:

```bash
cd generated

# View status
sudo docker-compose ps

# View logs
sudo docker-compose logs -f

# Stop network
sudo docker-compose down

# Restart network
sudo docker-compose restart

# Check mining
./scripts/check-mining.sh

# Check peers
./scripts/check-peer.sh
```

## Next Steps

1. **Verify Mining**: Run `./scripts/check-mining.sh` to ensure blocks are being produced
2. **Check Peers**: Run `./scripts/check-peer.sh` to verify node connections
3. **Access Frontend**: Open http://localhost:5214 in your browser
4. **Deploy Contracts**: Use the RPC endpoints to deploy your smart contracts

## Troubleshooting

If nodes aren't mining or connecting:
- Check logs: `sudo docker-compose logs -f subnet1`
- Verify network: `sudo docker network inspect docker_net`
- Check scripts: `./scripts/check-mining.sh` and `./scripts/check-peer.sh`
