const fs = require("fs");
const path = require("path");

// Configuration from environment
const TREASURY_ADDRESS = process.env.TREASURY_ADDRESS || process.argv[2];

if (!TREASURY_ADDRESS) {
    console.error("Error: TREASURY_ADDRESS not set");
    console.error("Usage: npm run set-treasury");
    console.error("   Or: TREASURY_ADDRESS=0x... npm run set-treasury");
    console.error("   Or set TREASURY_ADDRESS in .env file");
    process.exit(1);
}

// Validate address format
if (!TREASURY_ADDRESS.startsWith("0x") || TREASURY_ADDRESS.length !== 42) {
    console.error("Error: Invalid treasury address format");
    console.error("Address must be a valid Ethereum address (0x followed by 40 hex characters)");
    process.exit(1);
}

const genesisPath = path.join(__dirname, "../config/genesis.json");

try {
    // Read current genesis file
    const genesis = JSON.parse(fs.readFileSync(genesisPath, "utf8"));
    
    // Replace treasury placeholder
    const treasuryKey = Object.keys(genesis.alloc).find(key => 
        key.includes("TREASURY") || key.includes("PLACEHOLDER")
    );
    
    if (treasuryKey) {
        // Get the balance and comment from placeholder
        const balance = genesis.alloc[treasuryKey].balance;
        const comment = genesis.alloc[treasuryKey].comment;
        
        // Remove placeholder
        delete genesis.alloc[treasuryKey];
        
        // Add actual treasury address
        genesis.alloc[TREASURY_ADDRESS] = {
            balance: balance,
            comment: comment
        };
        
        console.log("✓ Treasury address updated in genesis.json");
        console.log(`  Old: ${treasuryKey}`);
        console.log(`  New: ${TREASURY_ADDRESS}`);
        console.log(`  Balance: ${balance} wei (${parseInt(balance) / 1e18} SRC)\n`);
    } else {
        // Check if treasury already exists
        if (genesis.alloc[TREASURY_ADDRESS]) {
            console.log("✓ Treasury address already set in genesis.json");
            console.log(`  Address: ${TREASURY_ADDRESS}`);
            console.log(`  Balance: ${genesis.alloc[TREASURY_ADDRESS].balance} wei\n`);
        } else {
            // Add new treasury allocation
            genesis.alloc[TREASURY_ADDRESS] = {
                balance: "1000000000000000000000000000",
                comment: "Company Treasury - 1,000,000,000 SRC (1 billion) - Total Supply"
            };
            console.log("✓ Treasury address added to genesis.json");
            console.log(`  Address: ${TREASURY_ADDRESS}`);
            console.log(`  Balance: 1,000,000,000 SRC\n`);
        }
    }
    
    // Write updated genesis file
    fs.writeFileSync(genesisPath, JSON.stringify(genesis, null, 2));
    console.log("✓ Genesis file updated successfully!");
    console.log("\nNext steps:");
    console.log("  1. Re-initialize chain nodes: docker-compose down -v && ./scripts/setup.sh");
    console.log("  2. Deploy bridge contract: TREASURY_ADDRESS=" + TREASURY_ADDRESS + " npm run deploy");
    
} catch (error) {
    console.error("Error updating genesis file:", error.message);
    process.exit(1);
}

