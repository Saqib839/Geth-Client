const { ethers } = require("ethers");

/**
 * API Examples for SRC Chain
 * 
 * This file demonstrates common operations on SRC Chain
 */

const RPC_URL = process.env.RPC_URL || "http://localhost:8549";

async function examples() {
    console.log("=========================================");
    console.log("SRC Chain API Examples");
    console.log("=========================================\n");

    const provider = new ethers.JsonRpcProvider(RPC_URL);

    // Example 1: Get Network Information
    console.log("1. Network Information");
    console.log("   --------------------");
    const network = await provider.getNetwork();
    console.log(`   Chain ID: ${network.chainId}`);
    console.log(`   Name: ${network.name}\n`);

    // Example 2: Get Latest Block
    console.log("2. Latest Block");
    console.log("   --------------------");
    const blockNumber = await provider.getBlockNumber();
    console.log(`   Block Number: ${blockNumber}`);
    
    const block = await provider.getBlock(blockNumber);
    console.log(`   Block Hash: ${block.hash}`);
    console.log(`   Timestamp: ${new Date(Number(block.timestamp) * 1000).toISOString()}`);
    console.log(`   Transactions: ${block.transactions.length}\n`);

    // Example 3: Get Account Balance
    console.log("3. Account Balance");
    console.log("   --------------------");
    const address = "0x58442e5F81dF6Ee374B1a5a4835019EAD3968223"; // Validator-1
    const balance = await provider.getBalance(address);
    console.log(`   Address: ${address}`);
    console.log(`   Balance: ${ethers.formatEther(balance)} SRC\n`);

    // Example 4: Get Gas Price
    console.log("4. Gas Information");
    console.log("   --------------------");
    const feeData = await provider.getFeeData();
    console.log(`   Gas Price: ${ethers.formatUnits(feeData.gasPrice, "gwei")} gwei`);
    if (feeData.maxFeePerGas) {
        console.log(`   Max Fee Per Gas: ${ethers.formatUnits(feeData.maxFeePerGas, "gwei")} gwei`);
    }
    console.log("");

    // Example 5: Get Transaction Count (Nonce)
    console.log("5. Transaction Count");
    console.log("   --------------------");
    const txCount = await provider.getTransactionCount(address);
    console.log(`   Address: ${address}`);
    console.log(`   Transaction Count (Nonce): ${txCount}\n`);

    // Example 6: Estimate Gas for Transaction
    console.log("6. Estimate Gas");
    console.log("   --------------------");
    const gasEstimate = await provider.estimateGas({
        to: "0x72617972142c685419F024032f55dD411247EF7a",
        value: ethers.parseEther("1.0")
    });
    console.log(`   Estimated Gas: ${gasEstimate.toString()}\n`);

    // Example 7: Get Transaction Receipt
    console.log("7. Transaction Receipt");
    console.log("   --------------------");
    // Get a recent transaction hash from the latest block
    if (block.transactions.length > 0) {
        const txHash = block.transactions[0];
        const receipt = await provider.getTransactionReceipt(txHash);
        console.log(`   Transaction Hash: ${txHash}`);
        console.log(`   Block Number: ${receipt.blockNumber}`);
        console.log(`   Status: ${receipt.status === 1 ? "Success" : "Failed"}`);
        console.log(`   Gas Used: ${receipt.gasUsed.toString()}\n`);
    } else {
        console.log("   No transactions in latest block\n");
    }

    // Example 8: Call Contract (if deployed)
    console.log("8. Contract Interaction");
    console.log("   --------------------");
    console.log("   Example contract call:");
    console.log("   const contract = new ethers.Contract(address, abi, provider);");
    console.log("   const value = await contract.someFunction();\n");

    // Example 9: Send Transaction (requires private key)
    console.log("9. Send Transaction");
    console.log("   --------------------");
    console.log("   To send a transaction:");
    console.log("   const wallet = new ethers.Wallet(privateKey, provider);");
    console.log("   const tx = await wallet.sendTransaction({");
    console.log("     to: '0x...',");
    console.log("     value: ethers.parseEther('1.0')");
    console.log("   });");
    console.log("   await tx.wait();\n");

    // Example 10: Event Listening
    console.log("10. Event Listening");
    console.log("    --------------------");
    console.log("    To listen for events:");
    console.log("    contract.on('EventName', (arg1, arg2, event) => {");
    console.log("      console.log('Event:', arg1, arg2);");
    console.log("    });\n");

    console.log("=========================================");
    console.log("Examples Complete!");
    console.log("=========================================");
}

// Run examples
examples().catch(console.error);

