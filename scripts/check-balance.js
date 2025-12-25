const { ethers } = require("ethers");

// Configuration from environment
const RPC_URL = process.env.RPC_URL || "http://localhost:8549";
const ADDRESS = process.env.CHECK_BALANCE_ADDRESS || process.argv[2];

if (!ADDRESS) {
    console.error("Error: Address required");
    console.error("Usage: ADDRESS=0x... npm run balance");
    console.error("   Or: npm run balance 0x...");
    process.exit(1);
}

async function checkBalance() {
    try {
        const provider = new ethers.JsonRpcProvider(RPC_URL);
        const balance = await provider.getBalance(ADDRESS);
        
        console.log("=========================================");
        console.log("Account Balance");
        console.log("=========================================");
        console.log(`Address: ${ADDRESS}`);
        console.log(`RPC URL: ${RPC_URL}`);
        console.log(`Balance: ${ethers.formatEther(balance)} SRC`);
        console.log(`Balance (Wei): ${balance.toString()}`);
    } catch (error) {
        console.error("Error:", error.message);
        process.exit(1);
    }
}

checkBalance();

