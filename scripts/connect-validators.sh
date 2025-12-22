#!/bin/bash

# Script to connect validators as peers using HTTP RPC

echo "Connecting validators..."

# Wait for nodes to be ready
sleep 3

# Get validator-1 enode via HTTP RPC
VALIDATOR1_ENODE=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
  python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@172.20.0.10:') if enode else '')" 2>/dev/null)

if [ -z "$VALIDATOR1_ENODE" ]; then
    echo "✗ Failed to get validator-1 enode"
    echo "  Make sure validator-1 is running and RPC is accessible"
    exit 1
fi

echo "Validator-1 enode: $VALIDATOR1_ENODE"

# Get validator-2 enode via HTTP RPC
VALIDATOR2_ENODE=$(curl -s -X POST http://localhost:8547 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_nodeInfo","params":[],"id":1}' | \
  python3 -c "import sys, json; result = json.load(sys.stdin); enode = result.get('result', {}).get('enode', ''); print(enode.replace('@127.0.0.1:', '@172.20.0.11:') if enode else '')" 2>/dev/null)

echo "Validator-2 enode: $VALIDATOR2_ENODE"

# Connect validator-2 to validator-1
RESULT1=$(curl -s -X POST http://localhost:8547 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$VALIDATOR1_ENODE\"],\"id\":1}")

# Connect validator-1 to validator-2
RESULT2=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"admin_addPeer\",\"params\":[\"$VALIDATOR2_ENODE\"],\"id\":1}")

if echo "$RESULT1" | grep -q '"result":true' && echo "$RESULT2" | grep -q '"result":true'; then
    echo "✓ Validators connected successfully"
else
    echo "✗ Failed to connect validators"
    echo "Result 1: $RESULT1"
    echo "Result 2: $RESULT2"
fi

# Verify connection
sleep 2
PEERS1=$(curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}' | \
  python3 -c "import sys, json; print(len(json.load(sys.stdin).get('result', [])))" 2>/dev/null || echo "0")

PEERS2=$(curl -s -X POST http://localhost:8547 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"admin_peers","params":[],"id":1}' | \
  python3 -c "import sys, json; print(len(json.load(sys.stdin).get('result', [])))" 2>/dev/null || echo "0")

echo "Validator-1 peer count: $PEERS1"
echo "Validator-2 peer count: $PEERS2"

