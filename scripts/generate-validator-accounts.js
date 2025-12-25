const fs = require('fs');
const path = require('path');
const { ethers } = require('ethers');

// This script generates new validator accounts and creates keystore files
// that can be imported into geth

const PROJECT_DIR = path.join(__dirname, '..');
const PASSWORD = 'password123';

// Generate validator 1 account
console.log('Generating validator accounts...\n');

const validator1Wallet = ethers.Wallet.createRandom();
const validator2Wallet = ethers.Wallet.createRandom();

console.log('Validator 1:');
console.log(`  Address: ${validator1Wallet.address}`);
console.log(`  Private Key: ${validator1Wallet.privateKey}\n`);

console.log('Validator 2:');
console.log(`  Address: ${validator2Wallet.address}`);
console.log(`  Private Key: ${validator2Wallet.privateKey}\n`);

// Create keystore JSON files
async function createKeystoreFiles() {
    // Create keystore for validator 1
    const validator1Keystore = await validator1Wallet.encrypt(PASSWORD);
    const validator1Dir = path.join(PROJECT_DIR, 'validator1-data', 'keystore');
    if (!fs.existsSync(validator1Dir)) {
        fs.mkdirSync(validator1Dir, { recursive: true });
    }
    
    // Geth uses a specific naming convention for keystore files
    const validator1KeystoreFile = path.join(validator1Dir, `UTC--${new Date().toISOString().replace(/[:-]|\.\d{3}/g, '')}--${validator1Wallet.address.slice(2)}`);
    fs.writeFileSync(validator1KeystoreFile, validator1Keystore);
    console.log(`✓ Created keystore for validator 1: ${path.basename(validator1KeystoreFile)}`);
    
    // Create keystore for validator 2
    const validator2Keystore = await validator2Wallet.encrypt(PASSWORD);
    const validator2Dir = path.join(PROJECT_DIR, 'validator2-data', 'keystore');
    if (!fs.existsSync(validator2Dir)) {
        fs.mkdirSync(validator2Dir, { recursive: true });
    }
    
    const validator2KeystoreFile = path.join(validator2Dir, `UTC--${new Date().toISOString().replace(/[:-]|\.\d{3}/g, '')}--${validator2Wallet.address.slice(2)}`);
    fs.writeFileSync(validator2KeystoreFile, validator2Keystore);
    console.log(`✓ Created keystore for validator 2: ${path.basename(validator2KeystoreFile)}\n`);
    
    console.log('IMPORTANT: You need to update the following files with these new addresses:');
    console.log('  1. config/genesis.json - Update alloc section and extraData field');
    console.log('  2. docker-compose.yml - Update --miner.etherbase and --unlock flags\n');
    console.log('Validator 1 Address:', validator1Wallet.address);
    console.log('Validator 2 Address:', validator2Wallet.address);
}

createKeystoreFiles().catch(console.error);

