const fs = require("fs");
const path = require("path");
const { ethers } = require("ethers");

// Get validator 1 private key from keystore
const keystoreDir = path.join(__dirname, "../validator1-data/keystore");
const password = "password123";

async function getValidatorKey() {
    const files = fs.readdirSync(keystoreDir);
    if (files.length === 0) {
        console.log("No keystore files found");
        return;
    }

    const keystoreFile = path.join(keystoreDir, files[0]);
    const keystore = JSON.parse(fs.readFileSync(keystoreFile, "utf8"));
    
    try {
        const wallet = await ethers.Wallet.fromEncryptedJsonSync(
            JSON.stringify(keystore),
            password
        );
        console.log("Validator 1 Account:");
        console.log(`  Address: ${wallet.address}`);
        console.log(`  Private Key: ${wallet.privateKey}`);
        console.log("\nUse this private key for deployment:");
        console.log(`export PRIVATE_KEY=${wallet.privateKey}`);
    } catch (error) {
        console.error("Error decrypting keystore:", error.message);
    }
}

getValidatorKey();

