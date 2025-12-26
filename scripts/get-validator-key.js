require('dotenv').config();
const fs = require("fs");
const path = require("path");
const { ethers } = require("ethers");

// Get validator private keys from keystores
const PROJECT_DIR = path.join(__dirname, "..");
const PASSWORD = process.env.VALIDATOR_PASSWORD || "password123";
const NUM_VALIDATORS = parseInt(process.env.NUM_VALIDATORS || "2", 10);

// Get validator index from command line argument (default: 1)
const validatorIndex = process.argv[2] ? parseInt(process.argv[2], 10) : null;

async function getValidatorKey(index) {
    const keystoreDir = path.join(PROJECT_DIR, `validator${index}-data`, "keystore");
    
    if (!fs.existsSync(keystoreDir)) {
        console.error(`Error: Validator ${index} keystore directory not found: ${keystoreDir}`);
        return null;
    }
    
    const files = fs.readdirSync(keystoreDir);
    if (files.length === 0) {
        console.error(`Error: No keystore files found for validator ${index}`);
        return null;
    }

    const keystoreFile = path.join(keystoreDir, files[0]);
    const keystore = JSON.parse(fs.readFileSync(keystoreFile, "utf8"));
    
    try {
        const wallet = await ethers.Wallet.fromEncryptedJsonSync(
            JSON.stringify(keystore),
            PASSWORD
        );
        return {
            index,
            address: wallet.address,
            privateKey: wallet.privateKey
        };
    } catch (error) {
        console.error(`Error decrypting keystore for validator ${index}:`, error.message);
        return null;
    }
}

async function getAllValidatorKeys() {
    console.log(`Retrieving keys for ${NUM_VALIDATORS} validator(s)...\n`);
    
    const results = [];
    for (let i = 1; i <= NUM_VALIDATORS; i++) {
        const result = await getValidatorKey(i);
        if (result) {
            results.push(result);
        }
    }
    
    if (results.length === 0) {
        console.error("No validator keys found");
        return;
    }
    
    console.log("Validator Accounts:");
    console.log("=".repeat(50));
    results.forEach(({ index, address, privateKey }) => {
        console.log(`\nValidator ${index}:`);
        console.log(`  Address: ${address}`);
        console.log(`  Private Key: ${privateKey}`);
    });
    
    console.log("\n" + "=".repeat(50));
    console.log("\nUse these private keys for deployment:");
    results.forEach(({ index, privateKey }) => {
        console.log(`export VALIDATOR${index}_PRIVATE_KEY=${privateKey}`);
    });
}

async function getSingleValidatorKey(index) {
    const result = await getValidatorKey(index);
    if (!result) {
        process.exit(1);
    }
    
    console.log(`Validator ${index} Account:`);
    console.log(`  Address: ${result.address}`);
    console.log(`  Private Key: ${result.privateKey}`);
    console.log("\nUse this private key for deployment:");
    console.log(`export PRIVATE_KEY=${result.privateKey}`);
}

// Main execution
if (validatorIndex) {
    getSingleValidatorKey(validatorIndex).catch(console.error);
} else {
    getAllValidatorKeys().catch(console.error);
}

