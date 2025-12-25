const { ethers } = require("ethers");
const fs = require("fs");
const path = require("path");

// Configuration from environment
const RPC_URL = process.env.RPC_URL || process.env.RPC_URL_VALIDATOR1 || "http://localhost:8545";
const PRIVATE_KEY = process.env.PRIVATE_KEY;
const TREASURY_ADDRESS = process.env.TREASURY_ADDRESS;

if (!PRIVATE_KEY) {
    console.error("Error: PRIVATE_KEY not set in .env file");
    console.error("Please set PRIVATE_KEY in .env file");
    process.exit(1);
}

if (!TREASURY_ADDRESS) {
    console.error("Error: TREASURY_ADDRESS not set in .env file");
    console.error("Please set TREASURY_ADDRESS in .env file");
    process.exit(1);
}

async function deployContracts() {
    console.log("=========================================");
    console.log("Deploying SRC Bridge to SRC Chain");
    console.log("=========================================\n");
    console.log("Note: SRC is a native token configured in genesis.json");
    console.log("      No ERC20 token contract deployment needed.\n");

    // Connect to network
    const provider = new ethers.JsonRpcProvider(RPC_URL);
    const wallet = new ethers.Wallet(PRIVATE_KEY, provider);

    console.log(`Connected to: ${RPC_URL}`);
    console.log(`Deployer address: ${wallet.address}`);
    console.log(`Treasury address: ${TREASURY_ADDRESS}\n`);

    // Check balance
    const balance = await provider.getBalance(wallet.address);
    console.log(`Deployer balance: ${ethers.formatEther(balance)} SRC\n`);

    if (balance === 0n) {
        console.log("⚠️  Warning: Deployer has zero balance. Please fund the account or use a funded private key.\n");
        console.log("You can get funds by:");
        console.log("1. Using one of the pre-funded accounts from genesis.json");
        console.log("2. Transferring from treasury wallet using transfer-from-treasury.js\n");
    }

    // Load compiled contract artifacts
    const bridgeArtifactPath = path.join(__dirname, "../artifacts/contracts/SRCBridge.sol/SRCBridge.json");

    if (!fs.existsSync(bridgeArtifactPath)) {
        throw new Error("SRCBridge artifact not found. Please run 'npm run compile' first.");
    }

    const bridgeArtifact = JSON.parse(fs.readFileSync(bridgeArtifactPath, "utf8"));

    // Validate treasury address
    if (TREASURY_ADDRESS === "0x0000000000000000000000000000000000000000") {
        throw new Error("TREASURY_ADDRESS environment variable must be set");
    }

    console.log("Deploying SRC Bridge (Native Token Bridge)...");
    const BridgeFactory = new ethers.ContractFactory(
        bridgeArtifact.abi,
        bridgeArtifact.bytecode,
        wallet
    );

    const bridge = await BridgeFactory.deploy(TREASURY_ADDRESS);
    const deployTx = bridge.deploymentTransaction();
    console.log(`  Transaction hash: ${deployTx.hash}`);
    console.log("  Waiting for transaction to be mined...");
    await deployTx.wait();
    await bridge.waitForDeployment();
    const bridgeAddress = await bridge.getAddress();
    console.log(`✓ SRC Bridge deployed at: ${bridgeAddress}\n`);

    // Verify deployment
    console.log("Verifying bridge deployment...");
    const treasury = await bridge.treasury();
    const admin = await bridge.admin();
    const isActive = await bridge.bridgeActive();
    
    console.log(`  Treasury: ${treasury}`);
    console.log(`  Admin: ${admin}`);
    console.log(`  Active: ${isActive ? "Yes" : "No"}\n`);

    // Get network info
    const network = await provider.getNetwork();
    const blockNumber = await provider.getBlockNumber();

    // Save deployment addresses
    const deploymentInfo = {
        network: "SRC Chain",
        chainId: Number(network.chainId),
        rpcUrl: RPC_URL,
        blockNumber: blockNumber,
        token: {
            type: "native",
            name: "SRC",
            symbol: "SRC",
            decimals: 18,
            totalSupply: "1000000000000000000000000000",
            note: "Native token configured in genesis.json, not an ERC20 contract"
        },
        contracts: {
            srcBridge: bridgeAddress
        },
        treasury: TREASURY_ADDRESS,
        deployer: wallet.address,
        timestamp: new Date().toISOString(),
        transactions: {
            srcBridge: bridge.deploymentTransaction().hash
        }
    };

    const deploymentPath = path.join(__dirname, "../deployments/deployment.json");
    fs.mkdirSync(path.dirname(deploymentPath), { recursive: true });
    fs.writeFileSync(deploymentPath, JSON.stringify(deploymentInfo, null, 2));
    console.log(`✓ Deployment info saved to: ${deploymentPath}\n`);

    console.log("=========================================");
    console.log("Deployment Complete!");
    console.log("=========================================");
    console.log("\nContract Addresses:");
    console.log(`  SRC Bridge: ${bridgeAddress}`);
    console.log(`  Treasury:   ${TREASURY_ADDRESS}`);
    console.log(`\nNetwork: Chain ID ${network.chainId}`);
    console.log(`Block Number: ${blockNumber}`);
    console.log("\nNative SRC Token:");
    console.log("  - Configured in genesis.json");
    console.log("  - Total Supply: 1,000,000,000 SRC (1 billion)");
    console.log("  - Decimals: 18");
    console.log("  - Allocated to treasury wallet");
    console.log("\nNext Steps:");
    console.log("  1. Transfer SRC from treasury using: node scripts/transfer-from-treasury.js");
    console.log("  2. Test bridge deposit: node scripts/test-bridge.js");
    console.log("");
}

deployContracts()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });

