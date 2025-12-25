const API_BASE = '';

// Tab management
function showTab(tabName) {
    document.querySelectorAll('.tab-content').forEach(tab => {
        tab.classList.remove('active');
    });
    document.querySelectorAll('.tab-btn').forEach(btn => {
        btn.classList.remove('active');
    });
    
    document.getElementById(tabName).classList.add('active');
    event.target.classList.add('active');
    
    // Refresh data when switching tabs
    if (tabName === 'dashboard') {
        loadDashboard();
    } else if (tabName === 'chain') {
        loadChainControl();
    } else if (tabName === 'nodes') {
        loadNodesInfo();
    } else if (tabName === 'logs') {
        loadLogs();
    }
}

// Status updates
async function updateStatus() {
    try {
        const [chainStatus, blockInfo, networkInfo, peers] = await Promise.all([
            fetch(`${API_BASE}/api/chain/status`).then(r => r.json()),
            fetch(`${API_BASE}/api/chain/blocks`).then(r => r.json()).catch(() => ({ blockNumber: '-' })),
            fetch(`${API_BASE}/api/network/info`).then(r => r.json()).catch(() => ({})),
            fetch(`${API_BASE}/api/network/peers`).then(r => r.json()).catch(() => ({ count: 0 }))
        ]);
        
        // Update status bar
        const summary = chainStatus.summary || {};
        const running = summary.running || chainStatus.containers?.filter(c => c.status === 'running').length || 0;
        const total = summary.total || chainStatus.containers?.length || 0;
        
        document.getElementById('chainStatus').textContent = 
            running > 0 ? `Running (${running}/${total})` : 'Stopped';
        document.getElementById('currentBlock').textContent = blockInfo.blockNumber || '-';
        document.getElementById('peerCount').textContent = peers.count || 0;
        document.getElementById('activeNodeCount').textContent = running || 0;
    } catch (error) {
        console.error('Status update error:', error);
        document.getElementById('chainStatus').textContent = 'Error';
    }
}

// Dashboard
async function loadDashboard() {
    try {
        const [networkInfo, blockInfo, chainStatus, nodesInfo] = await Promise.all([
            fetch(`${API_BASE}/api/network/info`).then(r => r.json()),
            fetch(`${API_BASE}/api/chain/blocks`).then(r => r.json()),
            fetch(`${API_BASE}/api/chain/status`).then(r => r.json()),
            fetch(`${API_BASE}/api/nodes/info`).then(r => r.json()).catch(() => ({ nodes: [] }))
        ]);
        
        // Network Info
        document.getElementById('networkInfo').innerHTML = `
            <p><strong>Chain ID:</strong> ${networkInfo.chainId}</p>
            <p><strong>RPC URL:</strong> ${networkInfo.rpcUrl}</p>
            <p><strong>Gas Price:</strong> ${networkInfo.gasPrice} gwei</p>
        `;
        
        // Block Info
        document.getElementById('blockInfo').innerHTML = `
            <p><strong>Block Number:</strong> ${blockInfo.blockNumber}</p>
            <p><strong>Block Hash:</strong> <small>${blockInfo.blockHash}</small></p>
            <p><strong>Timestamp:</strong> ${new Date(blockInfo.timestamp).toLocaleString()}</p>
            <p><strong>Transactions:</strong> ${blockInfo.transactions}</p>
            <p><strong>Gas Used:</strong> ${blockInfo.gasUsed}</p>
        `;
        
        // Container Status
        const containers = chainStatus.containers || [];
        const summary = chainStatus.summary || {};
        document.getElementById('containerStatus').innerHTML = `
            <p><strong>Total:</strong> ${summary.total || containers.length}</p>
            <p><strong>Running:</strong> ${summary.running || 0}</p>
            <p><strong>Stopped:</strong> ${summary.stopped || 0}</p>
            <hr>
            ${containers.map(c => `
                <div class="container-item ${c.status === 'running' ? 'running' : 'stopped'}">
                    <strong>${c.name}</strong> - ${c.status}
                </div>
            `).join('') || '<p>No containers found</p>'}
        `;
        
        // Active Nodes Info
        const nodes = nodesInfo.nodes || [];
        const activeNodes = nodes.filter(n => n.status === 'running');
        document.getElementById('activeNodesInfo').innerHTML = `
            <p><strong>Total Nodes:</strong> ${nodesInfo.total || nodes.length}</p>
            <p><strong>Active Nodes:</strong> ${nodesInfo.running || activeNodes.length}</p>
            <p><strong>Validators:</strong> ${nodesInfo.validators || 0}</p>
            <p><strong>RPC Nodes:</strong> ${nodesInfo.rpcNodes || 0}</p>
            <hr>
            ${activeNodes.map(n => `
                <div class="container-item running">
                    <strong>${n.name}</strong><br>
                    Type: ${n.type}<br>
                    ${n.blockNumber !== null ? `Block: ${n.blockNumber}<br>` : ''}
                    ${n.peers !== null ? `Peers: ${n.peers}<br>` : ''}
                    ${n.isMining !== null ? `Mining: ${n.isMining ? 'Yes' : 'No'}` : ''}
                </div>
            `).join('') || '<p>No active nodes</p>'}
        `;
        
    } catch (error) {
        console.error('Dashboard load error:', error);
        document.getElementById('networkInfo').innerHTML = '<p class="error">Error loading data</p>';
    }
}

// Chain Control
async function loadChainControl() {
    try {
        const chainStatus = await fetch(`${API_BASE}/api/chain/status`).then(r => r.json());
        const containers = chainStatus.containers || [];
        document.getElementById('containersList').innerHTML = containers.map(c => `
            <div class="container-item ${c.status === 'running' ? 'running' : 'stopped'}">
                <strong>${c.name}</strong><br>
                Status: ${c.status}<br>
                Ports: ${c.ports || 'N/A'}
            </div>
        `).join('') || '<p>No containers found</p>';
    } catch (error) {
        console.error('Chain control load error:', error);
    }
}

async function startChain() {
    const resultDiv = document.getElementById('chainControlResult');
    resultDiv.innerHTML = '<div class="loading">Starting blockchain...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/chain/start`, { method: 'POST' });
        const result = await response.json();
        
        resultDiv.innerHTML = `<div class="result ${result.success ? 'success' : 'error'}">
            ${result.success ? '✅ ' : '❌ '}${result.message || result.error}
        </div>`;
        
        setTimeout(() => {
            loadChainControl();
            updateStatus();
        }, 2000);
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

async function stopChain() {
    const resultDiv = document.getElementById('chainControlResult');
    resultDiv.innerHTML = '<div class="loading">Stopping blockchain...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/chain/stop`, { method: 'POST' });
        const result = await response.json();
        
        resultDiv.innerHTML = `<div class="result ${result.success ? 'success' : 'error'}">
            ${result.success ? '✅ ' : '❌ '}${result.message || result.error}
        </div>`;
        
        setTimeout(() => {
            loadChainControl();
            updateStatus();
        }, 2000);
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

async function connectNodes() {
    const resultDiv = document.getElementById('chainControlResult');
    resultDiv.innerHTML = '<div class="loading">Connecting nodes...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/chain/connect`, { method: 'POST' });
        const result = await response.json();
        
        resultDiv.innerHTML = `<div class="result ${result.success ? 'success' : 'error'}">
            ${result.success ? '✅ Nodes connected' : '❌ ' + (result.error || 'Connection failed')}
            ${result.output ? '<pre>' + result.output + '</pre>' : ''}
        </div>`;
        
        setTimeout(updateStatus, 2000);
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Transaction
async function sendTransaction(event) {
    event.preventDefault();
    const resultDiv = document.getElementById('transactionResult');
    resultDiv.innerHTML = '<div class="loading">Sending transaction...</div>';
    
    try {
        const data = {
            privateKey: document.getElementById('txPrivateKey').value,
            toAddress: document.getElementById('txToAddress').value,
            amount: document.getElementById('txAmount').value,
            rpcUrl: document.getElementById('txRpcUrl').value
        };
        
        const response = await fetch(`${API_BASE}/api/transaction/send`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(data)
        });
        
        const result = await response.json();
        
        if (result.success) {
            resultDiv.innerHTML = `<div class="result success">
                ✅ Transaction Sent!<br>
                <strong>Hash:</strong> ${result.transactionHash}<br>
                <strong>Block:</strong> ${result.blockNumber}<br>
                <strong>From:</strong> ${result.from}<br>
                <strong>To:</strong> ${result.to}<br>
                <strong>Amount:</strong> ${result.amount} SRC<br>
                <strong>Gas Used:</strong> ${result.gasUsed}
            </div>`;
        } else {
            resultDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

async function checkTransaction() {
    const hash = document.getElementById('checkTxHash').value;
    if (!hash) {
        document.getElementById('transactionCheckResult').innerHTML = 
            '<div class="result error">Please enter a transaction hash</div>';
        return;
    }
    
    const resultDiv = document.getElementById('transactionCheckResult');
    resultDiv.innerHTML = '<div class="loading">Checking transaction...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/transaction/${hash}`);
        const result = await response.json();
        
        if (result.error) {
            resultDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
        } else {
            resultDiv.innerHTML = `<div class="result success">
                ✅ Transaction Found!<br>
                <strong>Hash:</strong> ${result.hash}<br>
                <strong>Block:</strong> ${result.blockNumber}<br>
                <strong>Status:</strong> ${result.status}<br>
                <strong>From:</strong> ${result.from}<br>
                <strong>To:</strong> ${result.to}<br>
                <strong>Gas Used:</strong> ${result.gasUsed}
            </div>`;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Contract
async function deployContract(event) {
    event.preventDefault();
    const resultDiv = document.getElementById('contractResult');
    resultDiv.innerHTML = '<div class="loading">Deploying contract...</div>';
    
    try {
        const data = {
            privateKey: document.getElementById('contractPrivateKey').value,
            contractPath: document.getElementById('contractPath').value,
            rpcUrl: document.getElementById('contractRpcUrl').value
        };
        
        const constructorArgs = document.getElementById('constructorArgs').value;
        if (constructorArgs) {
            try {
                data.constructorArgs = JSON.parse(constructorArgs);
            } catch (e) {
                resultDiv.innerHTML = '<div class="result error">Invalid JSON in constructor arguments</div>';
                return;
            }
        }
        
        const response = await fetch(`${API_BASE}/api/contract/deploy`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(data)
        });
        
        const result = await response.json();
        
        if (result.success) {
            resultDiv.innerHTML = `<div class="result success">
                ✅ Contract Deployed!<br>
                <strong>Address:</strong> ${result.contractAddress || 'See output below'}<br>
                <pre>${result.output}</pre>
            </div>`;
        } else {
            resultDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Account Balance
async function checkBalance() {
    const address = document.getElementById('balanceAddress').value;
    if (!address) {
        document.getElementById('balanceResult').innerHTML = 
            '<div class="result error">Please enter an address</div>';
        return;
    }
    
    const resultDiv = document.getElementById('balanceResult');
    resultDiv.innerHTML = '<div class="loading">Checking balance...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/account/balance/${address}`);
        const result = await response.json();
        
        if (result.error) {
            resultDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
        } else {
            resultDiv.innerHTML = `<div class="result success">
                ✅ Balance Found!<br>
                <strong>Address:</strong> ${result.address}<br>
                <strong>Balance:</strong> ${result.balance} SRC<br>
                <small>Wei: ${result.balanceWei}</small>
            </div>`;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Nodes
function toggleValidatorAddress() {
    const nodeType = document.getElementById('nodeType').value;
    const validatorGroup = document.getElementById('validatorAddressGroup');
    validatorGroup.style.display = nodeType === 'validator' ? 'block' : 'none';
}

async function addNode(event) {
    event.preventDefault();
    const resultDiv = document.getElementById('nodeResult');
    resultDiv.innerHTML = '<div class="loading">Adding node...</div>';
    
    try {
        const data = {
            nodeName: document.getElementById('nodeName').value,
            nodeType: document.getElementById('nodeType').value
        };
        
        if (data.nodeType === 'validator') {
            data.validatorAddress = document.getElementById('validatorAddress').value;
        }
        
        const response = await fetch(`${API_BASE}/api/node/add`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(data)
        });
        
        const result = await response.json();
        
        if (result.success) {
            resultDiv.innerHTML = `<div class="result success">
                ✅ Node added!<br>
                <pre>${result.output}</pre>
            </div>`;
        } else {
            resultDiv.innerHTML = `<div class="result error">❌ ${result.error || 'Failed to add node'}</div>`;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Node Configuration
async function configureNodes(event) {
    event.preventDefault();
    const resultDiv = document.getElementById('nodeConfigResult');
    resultDiv.innerHTML = '<div class="loading">Configuring nodes...</div>';
    
    try {
        const data = {
            numValidators: parseInt(document.getElementById('numValidators').value),
            numRpcNodes: parseInt(document.getElementById('numRpcNodes').value)
        };
        
        const response = await fetch(`${API_BASE}/api/nodes/configure`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(data)
        });
        
        const result = await response.json();
        
        if (result.success) {
            resultDiv.innerHTML = `<div class="result success">✅ ${result.message}<br>${result.note || ''}</div>`;
        } else {
            resultDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Load Nodes Info
async function loadNodesInfo() {
    const infoDiv = document.getElementById('nodesInfo');
    infoDiv.innerHTML = '<div class="loading">Loading node information...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/nodes/info`);
        const result = await response.json();
        
        if (result.error) {
            infoDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
            return;
        }
        
        infoDiv.innerHTML = `
            <p><strong>Total Nodes:</strong> ${result.total}</p>
            <p><strong>Running:</strong> ${result.running}</p>
            <p><strong>Validators:</strong> ${result.validators}</p>
            <p><strong>RPC Nodes:</strong> ${result.rpcNodes}</p>
            <hr>
            ${result.nodes.map(n => `
                <div class="container-item ${n.status === 'running' ? 'running' : 'stopped'}">
                    <strong>${n.name}</strong> (${n.type})<br>
                    Status: ${n.status}<br>
                    ${n.blockNumber !== null ? `Block: ${n.blockNumber}<br>` : ''}
                    ${n.peers !== null ? `Peers: ${n.peers}<br>` : ''}
                    ${n.isMining !== null ? `Mining: ${n.isMining ? 'Yes' : 'No'}<br>` : ''}
                    ${n.rpcUrl ? `RPC: ${n.rpcUrl}` : ''}
                </div>
            `).join('')}
        `;
    } catch (error) {
        infoDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Run Tests
async function runTests() {
    const resultDiv = document.getElementById('testResult');
    const testType = document.getElementById('testType').value;
    
    resultDiv.innerHTML = '<div class="loading">Running tests...</div>';
    
    try {
        const response = await fetch(`${API_BASE}/api/tests/run`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ testType })
        });
        
        const result = await response.json();
        
        if (result.success) {
            resultDiv.innerHTML = `
                <div class="result success">
                    ✅ Tests Completed!<br>
                    <strong>Test Type:</strong> ${result.testType}<br>
                    <strong>Timestamp:</strong> ${new Date(result.timestamp).toLocaleString()}<br>
                    <hr>
                    <pre style="background: #f8f9fa; padding: 15px; border-radius: 4px; overflow-x: auto; max-height: 500px; overflow-y: auto;">${result.output || 'No output'}</pre>
                </div>
            `;
        } else {
            resultDiv.innerHTML = `
                <div class="result error">
                    ❌ Tests Failed<br>
                    <pre style="background: #f8f9fa; padding: 15px; border-radius: 4px; overflow-x: auto; max-height: 500px; overflow-y: auto;">${result.error || result.output || 'Unknown error'}</pre>
                </div>
            `;
        }
    } catch (error) {
        resultDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

// Load Logs
let logAutoRefreshInterval = null;

async function loadLogs() {
    const outputDiv = document.getElementById('logsOutput');
    const container = document.getElementById('logContainer').value;
    const lines = document.getElementById('logLines').value;
    
    outputDiv.innerHTML = '<div class="loading">Loading logs...</div>';
    
    try {
        const url = container 
            ? `${API_BASE}/api/logs/${container}?lines=${lines}`
            : `${API_BASE}/api/logs?lines=${lines}`;
        
        const response = await fetch(url);
        const result = await response.json();
        
        if (result.error) {
            outputDiv.innerHTML = `<div class="result error">❌ ${result.error}</div>`;
            return;
        }
        
        const logText = result.logs || 'No logs available';
        outputDiv.innerHTML = `
            <div class="result info">
                <strong>Container:</strong> ${container || 'All Containers'}<br>
                <strong>Lines:</strong> ${lines}<br>
                <strong>Timestamp:</strong> ${new Date(result.timestamp).toLocaleString()}<br>
                <hr>
                <pre style="background: #1e1e1e; color: #d4d4d4; padding: 15px; border-radius: 4px; overflow-x: auto; max-height: 600px; overflow-y: auto; font-family: 'Courier New', monospace; font-size: 0.9em; white-space: pre-wrap; word-wrap: break-word;">${logText}</pre>
            </div>
        `;
        
        // Auto-scroll to bottom
        const pre = outputDiv.querySelector('pre');
        if (pre) {
            pre.scrollTop = pre.scrollHeight;
        }
    } catch (error) {
        outputDiv.innerHTML = `<div class="result error">Error: ${error.message}</div>`;
    }
}

function autoRefreshLogs() {
    const btn = document.getElementById('autoRefreshBtn');
    const isOn = btn.textContent.includes('ON');
    
    if (isOn) {
        // Turn off
        clearInterval(logAutoRefreshInterval);
        logAutoRefreshInterval = null;
        btn.textContent = 'Auto Refresh: OFF';
        btn.classList.remove('btn-success');
        btn.classList.add('btn-info');
    } else {
        // Turn on
        loadLogs(); // Load immediately
        logAutoRefreshInterval = setInterval(loadLogs, 5000); // Refresh every 5 seconds
        btn.textContent = 'Auto Refresh: ON';
        btn.classList.remove('btn-info');
        btn.classList.add('btn-success');
    }
}

// Auto-refresh status every 5 seconds
setInterval(updateStatus, 5000);

// Initial load
updateStatus();
loadDashboard();
loadNodesInfo();

