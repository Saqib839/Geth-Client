const express = require('express');
const { exec } = require('child_process');
const { promisify } = require('util');
const { ethers } = require('ethers');
const fs = require('fs');
const path = require('path');

const execAsync = promisify(exec);
const app = express();
const PORT = process.env.UI_PORT || 3000;

// Middleware
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// RPC URL configuration
const RPC_URLS = {
    validator1: 'http://localhost:8545',
    validator2: 'http://localhost:8547',
    rpc: 'http://localhost:8549'
};

// Helper function to execute shell commands
async function execCommand(command, cwd = process.cwd()) {
    try {
        const { stdout, stderr } = await execAsync(command, { cwd });
        return { success: true, output: stdout, error: stderr };
    } catch (error) {
        return { success: false, output: error.stdout, error: error.stderr || error.message };
    }
}

// ==================== API Routes ====================

// Health check
app.get('/api/health', (req, res) => {
    res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Get chain status with detailed node information
app.get('/api/chain/status', async (req, res) => {
    try {
        const { stdout } = await execAsync('docker-compose ps --format json', { cwd: process.cwd() });
        const containers = stdout.trim().split('\n').filter(Boolean).map(JSON.parse);
        
        const running = containers.filter(c => c.State === 'running').length;
        const stopped = containers.filter(c => c.State !== 'running').length;
        const validators = containers.filter(c => c.Name.includes('validator')).length;
        const rpcNodes = containers.filter(c => c.Name.includes('rpc')).length;
        
        const status = {
            containers: containers.map(c => ({
                name: c.Name,
                status: c.State,
                ports: c.Ports,
                type: c.Name.includes('validator') ? 'validator' : c.Name.includes('rpc') ? 'rpc' : 'unknown'
            })),
            summary: {
                total: containers.length,
                running,
                stopped,
                validators,
                rpcNodes
            },
            timestamp: new Date().toISOString()
        };
        
        res.json(status);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get block information
app.get('/api/chain/blocks', async (req, res) => {
    try {
        const rpcUrl = RPC_URLS.rpc;
        const provider = new ethers.JsonRpcProvider(rpcUrl);
        
        const blockNumber = await provider.getBlockNumber();
        const block = await provider.getBlock(blockNumber);
        
        res.json({
            blockNumber,
            blockHash: block.hash,
            timestamp: new Date(Number(block.timestamp) * 1000).toISOString(),
            transactions: block.transactions.length,
            gasUsed: block.gasUsed.toString(),
            gasLimit: block.gasLimit.toString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Start blockchain
app.post('/api/chain/start', async (req, res) => {
    try {
        const result = await execCommand('docker-compose up -d');
        if (result.success) {
            // Wait a bit then connect nodes
            setTimeout(async () => {
                await execCommand('./scripts/connect-validators.sh');
            }, 5000);
            res.json({ success: true, message: 'Blockchain started' });
        } else {
            res.status(500).json({ success: false, error: result.error });
        }
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Stop blockchain
app.post('/api/chain/stop', async (req, res) => {
    try {
        const result = await execCommand('docker-compose down');
        res.json({ success: result.success, message: 'Blockchain stopped' });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Connect nodes
app.post('/api/chain/connect', async (req, res) => {
    try {
        const result = await execCommand('./scripts/connect-validators.sh');
        res.json({ success: result.success, output: result.output, error: result.error });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get account balance
app.get('/api/account/balance/:address', async (req, res) => {
    try {
        const { address } = req.params;
        const provider = new ethers.JsonRpcProvider(RPC_URLS.rpc);
        const balance = await provider.getBalance(address);
        res.json({ 
            address, 
            balance: ethers.formatEther(balance),
            balanceWei: balance.toString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Send transaction
app.post('/api/transaction/send', async (req, res) => {
    try {
        const { privateKey, toAddress, amount, rpcUrl } = req.body;
        
        if (!privateKey || !toAddress || !amount) {
            return res.status(400).json({ error: 'Missing required fields: privateKey, toAddress, amount' });
        }
        
        const provider = new ethers.JsonRpcProvider(rpcUrl || RPC_URLS.rpc);
        const wallet = new ethers.Wallet(privateKey, provider);
        
        const tx = await wallet.sendTransaction({
            to: toAddress,
            value: ethers.parseEther(amount.toString())
        });
        
        const receipt = await tx.wait();
        
        res.json({
            success: true,
            transactionHash: tx.hash,
            blockNumber: receipt.blockNumber,
            from: wallet.address,
            to: toAddress,
            amount: amount,
            gasUsed: receipt.gasUsed.toString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get transaction receipt
app.get('/api/transaction/:hash', async (req, res) => {
    try {
        const { hash } = req.params;
        const provider = new ethers.JsonRpcProvider(RPC_URLS.rpc);
        const receipt = await provider.getTransactionReceipt(hash);
        
        if (!receipt) {
            return res.status(404).json({ error: 'Transaction not found' });
        }
        
        res.json({
            hash: receipt.hash,
            blockNumber: receipt.blockNumber,
            blockHash: receipt.blockHash,
            status: receipt.status === 1 ? 'success' : 'failed',
            from: receipt.from,
            to: receipt.to,
            gasUsed: receipt.gasUsed.toString(),
            effectiveGasPrice: receipt.gasPrice?.toString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Deploy contract
app.post('/api/contract/deploy', async (req, res) => {
    try {
        const { privateKey, contractPath, constructorArgs, rpcUrl } = req.body;
        
        if (!privateKey || !contractPath) {
            return res.status(400).json({ error: 'Missing required fields: privateKey, contractPath' });
        }
        
        // Set environment variables and run deploy script
        const env = {
            ...process.env,
            RPC_URL: rpcUrl || RPC_URLS.rpc,
            PRIVATE_KEY: privateKey,
            CONTRACT_PATH: contractPath
        };
        
        if (constructorArgs) {
            env.CONSTRUCTOR_ARGS = JSON.stringify(constructorArgs);
        }
        
        const result = await execAsync('node scripts/deploy-smart-contract.js', {
            cwd: process.cwd(),
            env: env
        }).then(({ stdout, stderr }) => ({
            success: true,
            output: stdout,
            error: stderr
        })).catch(error => ({
            success: false,
            output: error.stdout,
            error: error.stderr || error.message
        }));
        
        if (result.success) {
            // Try to extract contract address from output
            const addressMatch = result.output.match(/Contract address: (0x[a-fA-F0-9]{40})/);
            res.json({
                success: true,
                contractAddress: addressMatch ? addressMatch[1] : null,
                output: result.output
            });
        } else {
            res.status(500).json({ success: false, error: result.error });
        }
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get network info
app.get('/api/network/info', async (req, res) => {
    try {
        const provider = new ethers.JsonRpcProvider(RPC_URLS.rpc);
        const [network, blockNumber, feeData] = await Promise.all([
            provider.getNetwork(),
            provider.getBlockNumber(),
            provider.getFeeData()
        ]);
        
        res.json({
            chainId: Number(network.chainId),
            blockNumber,
            gasPrice: ethers.formatUnits(feeData.gasPrice, 'gwei'),
            rpcUrl: RPC_URLS.rpc
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get peers
app.get('/api/network/peers', async (req, res) => {
    try {
        const provider = new ethers.JsonRpcProvider(RPC_URLS.rpc);
        const peers = await provider.send('admin_peers', []);
        res.json({ peers: peers || [], count: peers?.length || 0 });
    } catch (error) {
        res.status(500).json({ error: error.message, peers: [] });
    }
});

// Add node
app.post('/api/node/add', async (req, res) => {
    try {
        const { nodeName, nodeType, validatorAddress } = req.body;
        
        if (!nodeName || !nodeType) {
            return res.status(400).json({ error: 'Missing required fields: nodeName, nodeType' });
        }
        
        let command = `./scripts/add-node.sh ${nodeName} ${nodeType}`;
        if (nodeType === 'validator' && validatorAddress) {
            command += ` ${validatorAddress}`;
        }
        
        const result = await execCommand(command);
        res.json({ success: result.success, output: result.output, error: result.error });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Configure number of nodes
app.post('/api/nodes/configure', async (req, res) => {
    try {
        const { numValidators, numRpcNodes } = req.body;
        
        if (!numValidators || numValidators < 1) {
            return res.status(400).json({ error: 'At least 1 validator is required' });
        }
        
        if (!numRpcNodes || numRpcNodes < 0) {
            return res.status(400).json({ error: 'RPC nodes must be 0 or more' });
        }
        
        // This would generate/update docker-compose.yml with specified number of nodes
        // For now, we'll use the existing setup and add nodes as needed
        res.json({ 
            success: true, 
            message: `Configuration: ${numValidators} validators, ${numRpcNodes} RPC nodes`,
            note: 'Use "Add Node" to add additional nodes. Default setup has 2 validators and 1 RPC node.'
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Run tests
app.post('/api/tests/run', async (req, res) => {
    try {
        const { testType } = req.body; // 'chain', 'bridge', or 'all'
        
        let command = 'npm run test-chain';
        if (testType === 'bridge') {
            command = 'npm run test-bridge';
        } else if (testType === 'all') {
            command = 'npm run test-chain && npm run test-bridge';
        }
        
        const result = await execCommand(command);
        
        res.json({
            success: result.success,
            output: result.output,
            error: result.error,
            testType: testType || 'chain',
            timestamp: new Date().toISOString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get container logs
app.get('/api/logs/:container', async (req, res) => {
    try {
        const { container } = req.params;
        const { lines = 100 } = req.query;
        
        const result = await execCommand(`docker-compose logs --tail=${lines} ${container}`);
        
        res.json({
            container,
            logs: result.output || result.error,
            success: result.success,
            timestamp: new Date().toISOString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get all logs
app.get('/api/logs', async (req, res) => {
    try {
        const { lines = 100 } = req.query;
        const result = await execCommand(`docker-compose logs --tail=${lines}`);
        
        res.json({
            logs: result.output || result.error,
            success: result.success,
            timestamp: new Date().toISOString()
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Get detailed node information
app.get('/api/nodes/info', async (req, res) => {
    try {
        const { stdout: containers } = await execAsync('docker-compose ps --format json', { cwd: process.cwd() });
        const containerList = containers.trim().split('\n').filter(Boolean).map(JSON.parse);
        
        const nodeInfo = await Promise.all(containerList.map(async (container) => {
            const nodeName = container.Name;
            let rpcUrl = null;
            let blockNumber = null;
            let peers = null;
            let isMining = null;
            
            // Determine RPC URL based on container name
            if (nodeName.includes('validator-1')) {
                rpcUrl = RPC_URLS.validator1;
            } else if (nodeName.includes('validator-2')) {
                rpcUrl = RPC_URLS.validator2;
            } else if (nodeName.includes('rpc')) {
                rpcUrl = RPC_URLS.rpc;
            }
            
            // Try to get node info if running and RPC is available
            if (container.State === 'running' && rpcUrl) {
                try {
                    const provider = new ethers.JsonRpcProvider(rpcUrl);
                    const [blockNum, mining] = await Promise.all([
                        provider.getBlockNumber().catch(() => null),
                        provider.send('eth_mining', []).catch(() => null)
                    ]);
                    blockNumber = blockNum;
                    isMining = mining;
                    
                    try {
                        const peerList = await provider.send('admin_peers', []);
                        peers = Array.isArray(peerList) ? peerList.length : 0;
                    } catch (e) {
                        peers = 0;
                    }
                } catch (e) {
                    // Node not ready yet
                }
            }
            
            return {
                name: nodeName,
                status: container.State,
                type: nodeName.includes('validator') ? 'validator' : 'rpc',
                rpcUrl,
                blockNumber,
                peers,
                isMining,
                ports: container.Ports
            };
        }));
        
        res.json({
            nodes: nodeInfo,
            total: nodeInfo.length,
            running: nodeInfo.filter(n => n.status === 'running').length,
            validators: nodeInfo.filter(n => n.type === 'validator').length,
            rpcNodes: nodeInfo.filter(n => n.type === 'rpc').length
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Start server - listen on all interfaces (0.0.0.0) to allow external access
const HOST = process.env.UI_HOST || '0.0.0.0';
app.listen(PORT, HOST, () => {
    console.log(`🚀 SRC Chain UI Server running on http://${HOST}:${PORT}`);
    console.log(`📊 Dashboard: http://${HOST}:${PORT}`);
    console.log(`🌐 Access from VM: http://localhost:${PORT}`);
    console.log(`🌐 Access from outside: http://<VM_IP>:${PORT}`);
    console.log(`\nTo find your VM IP, run: hostname -I or ip addr show`);
});

