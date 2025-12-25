const { ethers } = require("ethers");
const fs = require("fs");
const path = require("path");

/**
 * Deploy Smart Contract Script
 * 
 * Usage:
 *   RPC_URL=http://localhost:8545 \
 *   PRIVATE_KEY=0xYourPrivateKey \
 *   CONTRACT_PATH=contracts/MyContract.sol \
 *   node scripts/deploy-smart-contract.js
 */

async function deployContract() {
    const rpcUrl = process.env.RPC_URL || "http://localhost:8545";
    const privateKey = process.env.PRIVATE_KEY;
    const contractPath = process.env.CONTRACT_PATH;

    if (!privateKey) {
        console.error("Error: PRIVATE_KEY environment variable is required");
        process.exit(1);
    }

    if (!contractPath) {
        console.error("Error: CONTRACT_PATH environment variable is required");
        console.error("Example: CONTRACT_PATH=contracts/MyContract.sol");
        process.exit(1);
    }

    console.log("=========================================");
    console.log("Deploy Smart Contract");
    console.log("=========================================");
    console.log(`RPC URL: ${rpcUrl}`);
    console.log(`Contract: ${contractPath}`);
    console.log("");

    try {
        // Connect to provider
        const provider = new ethers.JsonRpcProvider(rpcUrl);
        
        // Create wallet
        const wallet = new ethers.Wallet(privateKey, provider);
        const deployerAddress = wallet.address;

        console.log(`Deployer: ${deployerAddress}`);

        // Check balance
        const balance = await provider.getBalance(deployerAddress);
        console.log(`Balance: ${ethers.formatEther(balance)} SRC`);

        // Get network info
        const network = await provider.getNetwork();
        console.log(`Chain ID: ${network.chainId}`);
        console.log("");

        // Read contract (assuming compiled artifacts exist)
        const contractName = path.basename(contractPath, ".sol");
        const artifactsPath = path.join(__dirname, "..", "artifacts", "contracts", contractName + ".sol", contractName + ".json");

        if (!fs.existsSync(artifactsPath)) {
            console.error(`Error: Contract artifacts not found at ${artifactsPath}`);
            console.error("Please compile the contract first: npm run compile");
            process.exit(1);
        }

        const contractArtifact = JSON.parse(fs.readFileSync(artifactsPath, "utf8"));
        const contractFactory = new ethers.ContractFactory(
            contractArtifact.abi,
            contractArtifact.bytecode,
            wallet
        );

        console.log("Deploying contract...");
        
        // Deploy with constructor arguments if provided
        const constructorArgs = process.env.CONSTRUCTOR_ARGS 
            ? JSON.parse(process.env.CONSTRUCTOR_ARGS)
            : [];

        const contract = await contractFactory.deploy(...constructorArgs);
        console.log(`Transaction Hash: ${contract.deploymentTransaction().hash}`);
        console.log("Waiting for deployment...");

        await contract.waitForDeployment();
        const contractAddress = await contract.getAddress();

        console.log("");
        console.log("=========================================");
        console.log("Contract Deployed!");
        console.log("=========================================");
        console.log(`Address: ${contractAddress}`);
        console.log(`Block Number: ${contract.deploymentTransaction().blockNumber || "Pending"}`);
        console.log("");

        // Save deployment info
        const deploymentDir = path.join(__dirname, "..", "deployments");
        if (!fs.existsSync(deploymentDir)) {
            fs.mkdirSync(deploymentDir, { recursive: true });
        }

        const deploymentInfo = {
            contractName: contractName,
            address: contractAddress,
            transactionHash: contract.deploymentTransaction().hash,
            blockNumber: contract.deploymentTransaction().blockNumber,
            chainId: Number(network.chainId),
            deployer: deployerAddress,
            timestamp: new Date().toISOString(),
            abi: contractArtifact.abi
        };

        const deploymentFile = path.join(deploymentDir, `${contractName}-${Date.now()}.json`);
        fs.writeFileSync(deploymentFile, JSON.stringify(deploymentInfo, null, 2));
        console.log(`Deployment info saved to: ${deploymentFile}`);

        return contractAddress;

    } catch (error) {
        console.error("Error deploying contract:", error.message);
        if (error.reason) {
            console.error("Reason:", error.reason);
        }
        process.exit(1);
    }
}

deployContract()
    .then((address) => {
        console.log(`\nContract address: ${address}`);
        process.exit(0);
    })
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });

