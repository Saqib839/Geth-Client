const { ethers } = require("ethers");
const fs = require("fs");
const path = require("path");

// Configuration from environment
const RPC_URL = process.env.RPC_URL || process.env.RPC_URL_VALIDATOR1 || "http://localhost:8545";
const PRIVATE_KEY = process.env.PRIVATE_KEY;
const BRIDGE_ADDRESS = process.env.BRIDGE_ADDRESS || process.argv[2];

async function testBridge() {
    console.log("=========================================");
    console.log("Test SRC Bridge (Native Token)");
    console.log("=========================================\n");

    if (!PRIVATE_KEY) {
        throw new Error("PRIVATE_KEY environment variable must be set");
    }

    // Load deployment info
    const deploymentPath = path.join(__dirname, "../deployments/deployment.json");
    let bridgeAddress = BRIDGE_ADDRESS;

    if (!bridgeAddress && fs.existsSync(deploymentPath)) {
        const deployment = JSON.parse(fs.readFileSync(deploymentPath, "utf8"));
        bridgeAddress = deployment.contracts?.srcBridge;
    }

    if (!bridgeAddress) {
        throw new Error("Bridge address not found. Deploy bridge first or set BRIDGE_ADDRESS environment variable");
    }

    // Connect to network
    const provider = new ethers.JsonRpcProvider(RPC_URL);
    const wallet = new ethers.Wallet(PRIVATE_KEY, provider);

    console.log(`Connected to: ${RPC_URL}`);
    console.log(`User address: ${wallet.address}`);
    console.log(`Bridge address: ${bridgeAddress}\n`);

    // Check balance
    const balance = await provider.getBalance(wallet.address);
    console.log(`User balance: ${ethers.formatEther(balance)} SRC\n`);

    if (balance === 0n) {
        throw new Error("User has zero balance. Transfer SRC from treasury first.");
    }

    // Load bridge ABI
    const bridgeArtifactPath = path.join(__dirname, "../artifacts/contracts/SRCBridge.sol/SRCBridge.json");
    if (!fs.existsSync(bridgeArtifactPath)) {
        throw new Error("Bridge artifact not found. Please compile contracts first.");
    }

    const bridgeArtifact = JSON.parse(fs.readFileSync(bridgeArtifactPath, "utf8"));
    const bridge = new ethers.Contract(bridgeAddress, bridgeArtifact.abi, wallet);

    // Test 1: Check bridge status
    console.log("Test 1: Check bridge status...");
    const isActive = await bridge.bridgeActive();
    const treasury = await bridge.treasury();
    const admin = await bridge.admin();
    const bridgeBalance = await bridge.getBridgeBalance();

    console.log(`  Active: ${isActive ? "Yes" : "No"}`);
    console.log(`  Treasury: ${treasury}`);
    console.log(`  Admin: ${admin}`);
    console.log(`  Bridge Balance: ${ethers.formatEther(bridgeBalance)} SRC\n`);

    // Test 2: Deposit to bridge
    console.log("Test 2: Deposit SRC to bridge (XDC_MAINNET)...");
    const depositAmount = ethers.parseEther("100"); // 100 SRC

    if (balance < depositAmount) {
        console.log(`  ⚠️  Skipping: Insufficient balance (need ${ethers.formatEther(depositAmount)} SRC)\n`);
    } else {
        const depositTx = await bridge.deposit(0, { // 0 = XDC_MAINNET
            value: depositAmount
        });
        console.log(`  Transaction hash: ${depositTx.hash}`);
        console.log("  Waiting for confirmation...");
        
        const depositReceipt = await depositTx.wait();
        console.log(`  ✓ Deposit confirmed in block ${depositReceipt.blockNumber}`);

        // Get deposit event
        const depositEvent = depositReceipt.logs.find(log => {
            try {
                const parsed = bridge.interface.parseLog(log);
                return parsed.name === "Deposit";
            } catch {
                return false;
            }
        });

        if (depositEvent) {
            const parsed = bridge.interface.parseLog(depositEvent);
            const depositId = parsed.args.depositId;
            console.log(`  Deposit ID: ${depositId}`);
            console.log(`  Amount: ${ethers.formatEther(parsed.args.amount)} SRC`);
            console.log(`  Target Chain: ${await bridge.getChainName(parsed.args.targetChain)}\n`);

            // Test 3: Check locked balance
            console.log("Test 3: Check locked balance...");
            const lockedBalance = await bridge.getLockedBalance(wallet.address);
            console.log(`  Locked Balance: ${ethers.formatEther(lockedBalance)} SRC\n`);
        }
    }

    // Test 4: Check bridge balance
    console.log("Test 4: Check bridge balance...");
    const finalBridgeBalance = await bridge.getBridgeBalance();
    console.log(`  Bridge Balance: ${ethers.formatEther(finalBridgeBalance)} SRC\n`);

    console.log("=========================================");
    console.log("Bridge Test Complete!");
    console.log("=========================================");
    console.log("\nNote: Withdrawals can only be performed by admin.");
    console.log("      Use bridge.withdraw() function with admin account.\n");
}

testBridge()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error("Error:", error.message);
        process.exit(1);
    });

