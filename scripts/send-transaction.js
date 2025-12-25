const { ethers } = require("ethers");

/**
 * Send Transaction Script
 * 
 * Usage:
 *   RPC_URL=http://localhost:8545 \
 *   PRIVATE_KEY=0xYourPrivateKey \
 *   TO_ADDRESS=0xRecipientAddress \
 *   AMOUNT=1.0 \
 *   node scripts/send-transaction.js
 */

async function sendTransaction() {
    const rpcUrl = process.env.RPC_URL || "http://localhost:8545";
    const privateKey = process.env.PRIVATE_KEY;
    const toAddress = process.env.TO_ADDRESS;
    const amount = process.env.AMOUNT || "1.0";

    if (!privateKey) {
        console.error("Error: PRIVATE_KEY environment variable is required");
        console.error("Usage: PRIVATE_KEY=0x... TO_ADDRESS=0x... RPC_URL=... node scripts/send-transaction.js");
        process.exit(1);
    }

    if (!toAddress) {
        console.error("Error: TO_ADDRESS environment variable is required");
        console.error("Usage: PRIVATE_KEY=0x... TO_ADDRESS=0x... RPC_URL=... node scripts/send-transaction.js");
        process.exit(1);
    }

    console.log("=========================================");
    console.log("Send Transaction");
    console.log("=========================================");
    console.log(`RPC URL: ${rpcUrl}`);
    console.log(`To: ${toAddress}`);
    console.log(`Amount: ${amount} SRC`);
    console.log("");

    try {
        // Connect to provider
        const provider = new ethers.JsonRpcProvider(rpcUrl);
        
        // Create wallet
        const wallet = new ethers.Wallet(privateKey, provider);
        const fromAddress = wallet.address;

        console.log(`From: ${fromAddress}`);

        // Check balance
        const balance = await provider.getBalance(fromAddress);
        console.log(`Balance: ${ethers.formatEther(balance)} SRC`);

        if (balance < ethers.parseEther(amount)) {
            console.error(`Error: Insufficient balance. Need ${amount} SRC, have ${ethers.formatEther(balance)} SRC`);
            process.exit(1);
        }

        // Get network info
        const network = await provider.getNetwork();
        console.log(`Chain ID: ${network.chainId}`);
        console.log("");

        // Get gas price
        const feeData = await provider.getFeeData();
        console.log(`Gas Price: ${ethers.formatUnits(feeData.gasPrice, "gwei")} gwei`);

        // Send transaction
        console.log("Sending transaction...");
        const tx = await wallet.sendTransaction({
            to: toAddress,
            value: ethers.parseEther(amount),
            gasLimit: 21000, // Standard transfer
        });

        console.log(`Transaction Hash: ${tx.hash}`);
        console.log("Waiting for confirmation...");

        // Wait for confirmation
        const receipt = await tx.wait();
        
        console.log("");
        console.log("=========================================");
        console.log("Transaction Confirmed!");
        console.log("=========================================");
        console.log(`Block Number: ${receipt.blockNumber}`);
        console.log(`Block Hash: ${receipt.blockHash}`);
        console.log(`Gas Used: ${receipt.gasUsed.toString()}`);
        console.log(`Status: ${receipt.status === 1 ? "Success" : "Failed"}`);
        console.log("");

        // Verify balance
        const newBalance = await provider.getBalance(fromAddress);
        const recipientBalance = await provider.getBalance(toAddress);
        
        console.log("Balances after transaction:");
        console.log(`  From: ${ethers.formatEther(newBalance)} SRC`);
        console.log(`  To: ${ethers.formatEther(recipientBalance)} SRC`);

    } catch (error) {
        console.error("Error sending transaction:", error.message);
        if (error.reason) {
            console.error("Reason:", error.reason);
        }
        process.exit(1);
    }
}

sendTransaction()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });

