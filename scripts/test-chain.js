require('dotenv').config();
const { ethers } = require("ethers");

// Configuration from .env
const NUM_VALIDATORS = parseInt(process.env.NUM_VALIDATORS || "2", 10);
const NUM_RPC_NODES = parseInt(process.env.NUM_RPC_NODES || "1", 10);

// Extract base URL and port from RPC_URL if provided, or use localhost
let RPC_URL_BASE = "http://localhost";
if (process.env.RPC_URL) {
    try {
        const url = new URL(process.env.RPC_URL);
        RPC_URL_BASE = `${url.protocol}//${url.hostname}`;
    } catch (e) {
        // If RPC_URL is invalid, use localhost
        RPC_URL_BASE = "http://localhost";
    }
}

// Build RPC URLs dynamically
const RPC_URLS = [];
const NODE_NAMES = [];

// Add RPC node URLs first (RPC node-1 always uses port 8545)
if (NUM_RPC_NODES > 0) {
    for (let i = 1; i <= NUM_RPC_NODES; i++) {
        // RPC node-1 uses fixed port 8545
        // Additional RPC nodes use ports after validators
        // Last validator WS port: 8548 + (NUM_VALIDATORS-1)*2
        // RPC node-i HTTP: last_validator_ws + 1 + (i-2)*2
        let port;
        if (i === 1) {
            port = 8545;
        } else {
            const lastValidatorWS = 8548 + (NUM_VALIDATORS - 1) * 2;
            port = lastValidatorWS + 1 + (i - 2) * 2;
        }
        RPC_URLS.push(`${RPC_URL_BASE}:${port}`);
        NODE_NAMES.push(`RPC Node${NUM_RPC_NODES > 1 ? `-${i}` : ""}`);
    }
}

// Add validator URLs
// Validators start from port 8547 (RPC node uses 8545)
// Pattern: 8547 + (i-1)*2
for (let i = 1; i <= NUM_VALIDATORS; i++) {
    const port = 8547 + (i - 1) * 2;
    RPC_URLS.push(`${RPC_URL_BASE}:${port}`);
    NODE_NAMES.push(`Validator-${i}`);
}

async function testChain() {
    console.log("=========================================");
    console.log("Testing SRC Chain");
    console.log("=========================================");
    console.log(`Configuration: ${NUM_VALIDATORS} validator(s), ${NUM_RPC_NODES} RPC node(s)\n`);

    for (let i = 0; i < RPC_URLS.length; i++) {
        const url = RPC_URLS[i];
        const nodeName = NODE_NAMES[i];
        
        console.log(`Testing ${nodeName} (${url})...`);
        
        try {
            const provider = new ethers.JsonRpcProvider(url);
            
            // Test 1: Get chain ID
            const network = await provider.getNetwork();
            console.log(`  ✓ Chain ID: ${network.chainId}`);
            
            // Test 2: Get block number
            const blockNumber = await provider.getBlockNumber();
            console.log(`  ✓ Latest Block: ${blockNumber}`);
            
            // Test 3: Get block details
            const block = await provider.getBlock(blockNumber);
            console.log(`  ✓ Block Hash: ${block.hash}`);
            console.log(`  ✓ Block Time: ${new Date(Number(block.timestamp) * 1000).toISOString()}`);
            console.log(`  ✓ Current Block Transactions: ${block.transactions.length}`);
            
            // Test 4: Get peer count
            try {
                const peerCount = await provider.send("net_peerCount", []);
                console.log(`  ✓ Peer Count: ${parseInt(peerCount, 16)}`);
            } catch (e) {
                console.log(`  ⚠ Peer Count: N/A (method not available)`);
            }
            
            // Test 5: Get gas price
            const feeData = await provider.getFeeData();
            console.log(`  ✓ Gas Price: ${ethers.formatUnits(feeData.gasPrice, "gwei")} gwei`);
            
            // Test 6: Check if mining
            try {
                const isMining = await provider.send("eth_mining", []);
                console.log(`  ✓ Mining: ${isMining ? "Yes" : "No"}`);
            } catch (e) {
                console.log(`  ⚠ Mining Status: N/A`);
            }
            
            console.log(`  ✓ ${nodeName} is operational\n`);
            
        } catch (error) {
            console.error(`  ✗ ${nodeName} failed: ${error.message}\n`);
        }
    }
    
    // Test connectivity between nodes (test first two validators if available)
    if (NUM_VALIDATORS >= 2) {
        console.log("Testing Node Connectivity...");
        try {
            const provider1 = new ethers.JsonRpcProvider(RPC_URLS[0]);
            const provider2 = new ethers.JsonRpcProvider(RPC_URLS[1]);
            
            const block1 = await provider1.getBlockNumber();
            const block2 = await provider2.getBlockNumber();
            
            const diff = Math.abs(block1 - block2);
            if (diff <= 1) {
                console.log(`  ✓ Nodes are synced (block difference: ${diff})\n`);
            } else {
                console.log(`  ⚠ Nodes may be out of sync (block difference: ${diff})\n`);
            }
        } catch (error) {
            console.error(`  ✗ Connectivity test failed: ${error.message}\n`);
        }
    }
    
    console.log("=========================================");
    console.log("Chain Test Complete!");
    console.log("=========================================");
}

testChain()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });

