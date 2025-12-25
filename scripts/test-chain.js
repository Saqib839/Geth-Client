const { ethers } = require("ethers");

// Configuration
const RPC_URLS = [
    "http://localhost:8545",  // Validator-1
    "http://localhost:8547",  // Validator-2
    "http://localhost:8549"   // RPC Node
];

async function testChain() {
    console.log("=========================================");
    console.log("Testing SRC Chain");
    console.log("=========================================\n");

    for (let i = 0; i < RPC_URLS.length; i++) {
        const url = RPC_URLS[i];
        const nodeName = i === 0 ? "Validator-1" : i === 1 ? "Validator-2" : "RPC Node";
        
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
    
    // Test connectivity between nodes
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

