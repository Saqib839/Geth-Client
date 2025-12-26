require('dotenv').config();
const fs = require('fs');
const path = require('path');
const { ethers } = require('ethers');

// This script generates new validator accounts and creates keystore files
// that can be imported into geth

const PROJECT_DIR = path.join(__dirname, '..');
const PASSWORD = process.env.VALIDATOR_PASSWORD || 'password123';
const NUM_VALIDATORS = parseInt(process.env.NUM_VALIDATORS || '2', 10);

if (NUM_VALIDATORS < 1) {
    console.error('Error: NUM_VALIDATORS must be at least 1');
    process.exit(1);
}

// Generate validator accounts
console.log(`Generating ${NUM_VALIDATORS} validator account(s)...\n`);

const validators = [];
for (let i = 1; i <= NUM_VALIDATORS; i++) {
    const wallet = ethers.Wallet.createRandom();
    validators.push({ index: i, wallet });
    console.log(`Validator ${i}:`);
    console.log(`  Address: ${wallet.address}`);
    console.log(`  Private Key: ${wallet.privateKey}\n`);
}

// Create keystore JSON files
async function createKeystoreFiles() {
    const addresses = [];
    
    for (const validator of validators) {
        const { index, wallet } = validator;
        const keystore = await wallet.encrypt(PASSWORD);
        const validatorDir = path.join(PROJECT_DIR, `validator${index}-data`, 'keystore');
        
        if (!fs.existsSync(validatorDir)) {
            fs.mkdirSync(validatorDir, { recursive: true });
        }
        
        // Geth uses a specific naming convention for keystore files
        const keystoreFile = path.join(validatorDir, `UTC--${new Date().toISOString().replace(/[:-]|\.\d{3}/g, '')}--${wallet.address.slice(2)}`);
        fs.writeFileSync(keystoreFile, keystore);
        console.log(`✓ Created keystore for validator ${index}: ${path.basename(keystoreFile)}`);
        addresses.push(wallet.address);
    }
    
    console.log('\nIMPORTANT: You need to update the following files with these new addresses:');
    console.log('  1. config/genesis.json - Update alloc section and extraData field');
    console.log('  2. docker-compose.yml - Update --miner.etherbase and --unlock flags');
    console.log('  3. .env - Update VALIDATOR1_ADDRESS, VALIDATOR2_ADDRESS, etc.\n');
    console.log('Validator Addresses:');
    addresses.forEach((addr, idx) => {
        console.log(`  Validator ${idx + 1}: ${addr}`);
    });
}

createKeystoreFiles().catch(console.error);

