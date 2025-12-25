const { ethers } = require("ethers");
const fs = require("fs");
const path = require("path");

// Configuration from environment
const RPC_URL = process.env.RPC_URL || process.env.RPC_URL_RPC_NODE || "http://localhost:8549";
const TREASURY_PRIVATE_KEY = process.env.TREASURY_PRIVATE_KEY;
const RECIPIENT_ADDRESS = process.env.RECIPIENT_ADDRESS || process.env.TO_ADDRESS;
const AMOUNT = process.env.AMOUNT || "1000000"; // Default: 1M SRC

async function transferFromTreasury() {
    console.log("=========================================");
    console.log("Transfer SRC from Treasury Wallet");
    console.log("=========================================\n");

    if (!TREASURY_PRIVATE_KEY) {
        throw new Error("TREASURY_PRIVATE_KEY environment variable must be set");
    }

    if (!RECIPIENT_ADDRESS) {
        throw new Error("RECIPIENT_ADDRESS environment variable must be set");
    }

    // Connect to network
    const provider = new ethers.JsonRpcProvider(RPC_URL);
    const treasuryWallet = new ethers.Wallet(TREASURY_PRIVATE_KEY, provider);

    console.log(`Connected to: ${RPC_URL}`);
    console.log(`Treasury address: ${treasuryWallet.address}`);
    console.log(`Recipient address: ${RECIPIENT_ADDRESS}`);
    console.log(`Amount: ${AMOUNT} SRC\n`);

    // Check treasury balance
    const balance = await provider.getBalance(treasuryWallet.address);
    console.log(`Treasury balance: ${ethers.formatEther(balance)} SRC\n`);

    if (balance === 0n) {
        throw new Error("Treasury wallet has zero balance. Check genesis.json allocation.");
    }

    // Parse amount
    const amountWei = ethers.parseEther(AMOUNT);

    if (balance < amountWei) {
        throw new Error(`Insufficient balance. Treasury has ${ethers.formatEther(balance)} SRC, trying to send ${AMOUNT} SRC`);
    }

    // Send transaction
    console.log("Sending transaction...");
    const tx = await treasuryWallet.sendTransaction({
        to: RECIPIENT_ADDRESS,
        value: amountWei
    });

    console.log(`  Transaction hash: ${tx.hash}`);
    console.log("  Waiting for confirmation...");
    
    const receipt = await tx.wait();
    console.log(`✓ Transaction confirmed in block ${receipt.blockNumber}\n`);

    // Verify transfer
    const recipientBalance = await provider.getBalance(RECIPIENT_ADDRESS);
    const newTreasuryBalance = await provider.getBalance(treasuryWallet.address);

    console.log("=========================================");
    console.log("Transfer Complete!");
    console.log("=========================================");
    console.log(`\nRecipient balance: ${ethers.formatEther(recipientBalance)} SRC`);
    console.log(`Treasury balance: ${ethers.formatEther(newTreasuryBalance)} SRC`);
    console.log(`\nTransaction: ${tx.hash}`);
    console.log("");
}

transferFromTreasury()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error("Error:", error.message);
        process.exit(1);
    });

