# XDC Subnet Network Structure

## Overview

Your XDC Subnet deployment consists of:

## Validator Nodes: 7

Each validator node runs both:
- **Validator functionality** (block production/consensus)
- **RPC server** (for API access)

### Validator Details:

| Node | RPC Port | P2P Port | Status Port | IP Address |
|------|----------|----------|------------|------------|
| subnet1 | 8545 | 20303 | 9555 | 192.168.25.11 |
| subnet2 | 8546 | 20304 | 9556 | 192.168.25.12 |
| subnet3 | 8547 | 20305 | 9557 | 192.168.25.13 |
| subnet4 | 8548 | 20306 | 9558 | 192.168.25.14 |
| subnet5 | 8549 | 20307 | 9559 | 192.168.25.15 |
| subnet6 | 8550 | 20308 | 9560 | 192.168.25.16 |
| subnet7 | 8551 | 20309 | 9561 | 192.168.25.17 |

## Supporting Services

### Bootnode
- **Purpose**: Network discovery and peer connection
- **Port**: 20301
- **IP**: 192.168.25.51

### Relayer
- **Purpose**: Cross-chain communication with parent network
- **Port**: 5215
- **IP**: 192.168.25.52

### Stats Service
- **Purpose**: Network statistics and monitoring
- **Port**: 5213
- **IP**: 192.168.25.53

### Frontend
- **Purpose**: Web interface for subnet management
- **Port**: 5214
- **IP**: 192.168.25.54

## Network Architecture

```
┌─────────────────────────────────────────────────┐
│           XDC Subnet Network                    │
├─────────────────────────────────────────────────┤
│                                                  │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐      │
│  │ Subnet1  │  │ Subnet2  │  │ Subnet3  │      │
│  │ (8545)   │  │ (8546)   │  │ (8547)   │      │
│  └──────────┘  └──────────┘  └──────────┘      │
│                                                  │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐      │
│  │ Subnet4  │  │ Subnet5  │  │ Subnet6  │      │
│  │ (8548)   │  │ (8549)   │  │ (8550)   │      │
│  └──────────┘  └──────────┘  └──────────┘      │
│                                                  │
│  ┌──────────┐                                   │
│  │ Subnet7  │                                   │
│  │ (8551)   │                                   │
│  └──────────┘                                   │
│                                                  │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐      │
│  │ Bootnode │  │ Relayer  │  │  Stats   │      │
│  └──────────┘  └──────────┘  └──────────┘      │
│                                                  │
│  ┌──────────┐                                   │
│  │ Frontend │                                   │
│  └──────────┘                                   │
└─────────────────────────────────────────────────┘
```

## Key Points

1. **No Separate RPC Nodes**: In XDC Subnet, validators also serve as RPC nodes
2. **All Validators are RPC Nodes**: Each validator exposes an RPC endpoint
3. **7 Validators = 7 RPC Endpoints**: You have 7 RPC endpoints available
4. **Consensus**: Uses XDPoS (XinFin Delegated Proof of Stake)

## RPC Endpoints Summary

- **Primary RPC**: `http://localhost:8545` (subnet1)
- **All RPC Endpoints**: Ports 8545-8551
- **All endpoints support**: JSON-RPC, WebSocket (on same ports)

## Access Points

- **RPC API**: Any validator port (8545-8551)
- **Web Frontend**: http://localhost:5214
- **Stats Dashboard**: http://localhost:5213
- **Relayer API**: http://localhost:5215
