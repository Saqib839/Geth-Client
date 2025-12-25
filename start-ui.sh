#!/bin/bash

# Start SRC Chain UI
# This script starts the blockchain and UI together

set -e

echo "========================================="
echo "SRC Chain - Starting UI"
echo "========================================="
echo ""

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo "Error: Node.js is not installed"
    echo "Please install Node.js: https://nodejs.org/"
    exit 1
fi

# Check if dependencies are installed
if [ ! -d "node_modules" ]; then
    echo "Installing dependencies..."
    npm install
fi

# Check if blockchain is running
echo "Checking blockchain status..."
if ! docker ps | grep -q src-chain; then
    echo "Blockchain is not running. Starting blockchain..."
    docker-compose up -d
    echo "Waiting for nodes to start..."
    sleep 10
    echo "Connecting nodes..."
    ./scripts/connect-validators.sh
else
    echo "✓ Blockchain is already running"
fi

echo ""
echo "========================================="
echo "Starting Web UI..."
echo "========================================="
echo ""

# Get VM IP address
VM_IP=$(hostname -I | awk '{print $1}' || ip addr show | grep -oP 'inet \K[\d.]+' | grep -v '127.0.0.1' | head -1)

echo "🌐 UI will be available at:"
echo "   - From VM: http://localhost:3000"
if [ -n "$VM_IP" ]; then
    echo "   - From outside: http://${VM_IP}:3000"
else
    echo "   - From outside: http://<VM_IP>:3000"
    echo "   (Run 'hostname -I' to find your VM IP)"
fi
echo ""
echo "⚠️  Make sure port 3000 is open in your firewall/security group"
echo ""
echo "Press Ctrl+C to stop the UI server"
echo ""

# Start UI server
npm run ui

