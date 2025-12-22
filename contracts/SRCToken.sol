// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title SRC Token
 * @notice ERC20 token (DEPRECATED - SRC is now a native token configured in genesis)
 * @dev Supports roles for gas fees, liquidity boost pool, and bridge operations
 */
contract SRCToken {
    string public name = "SRC Token";
    string public symbol = "SRC";
    uint8 public decimals = 18;
    uint256 public totalSupply;

    // Role-based access control
    mapping(address => bool) public isGasFeeCollector;
    mapping(address => bool) public isLiquidityPool;
    mapping(address => bool) public isBridgeContract;
    mapping(address => bool) public isAdmin;

    // Token balances
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    // Events
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(
        address indexed owner,
        address indexed spender,
        uint256 value
    );
    event RoleGranted(address indexed account, string role);
    event RoleRevoked(address indexed account, string role);
    event GasFeeCollected(address indexed from, uint256 amount);
    event LiquidityAdded(address indexed pool, uint256 amount);
    event BridgeDeposit(
        address indexed from,
        uint256 amount,
        string targetChain
    );

    modifier onlyAdmin() {
        require(isAdmin[msg.sender], "SRC: Not admin");
        _;
    }

    modifier onlyGasFeeCollector() {
        require(isGasFeeCollector[msg.sender], "SRC: Not gas fee collector");
        _;
    }

    modifier onlyBridge() {
        require(isBridgeContract[msg.sender], "SRC: Not bridge contract");
        _;
    }

    constructor(uint256 _initialSupply) {
        totalSupply = _initialSupply * 10 ** decimals;
        balanceOf[msg.sender] = totalSupply;
        isAdmin[msg.sender] = true;
        emit Transfer(address(0), msg.sender, totalSupply);
    }

    /**
     * @notice Transfer tokens
     */
    function transfer(
        address _to,
        uint256 _value
    ) public returns (bool success) {
        require(balanceOf[msg.sender] >= _value, "SRC: Insufficient balance");
        balanceOf[msg.sender] -= _value;
        balanceOf[_to] += _value;
        emit Transfer(msg.sender, _to, _value);
        return true;
    }

    /**
     * @notice Approve spender
     */
    function approve(
        address _spender,
        uint256 _value
    ) public returns (bool success) {
        allowance[msg.sender][_spender] = _value;
        emit Approval(msg.sender, _spender, _value);
        return true;
    }

    /**
     * @notice Transfer from (for approvals)
     */
    function transferFrom(
        address _from,
        address _to,
        uint256 _value
    ) public returns (bool success) {
        require(balanceOf[_from] >= _value, "SRC: Insufficient balance");
        require(
            allowance[_from][msg.sender] >= _value,
            "SRC: Insufficient allowance"
        );
        balanceOf[_from] -= _value;
        balanceOf[_to] += _value;
        allowance[_from][msg.sender] -= _value;
        emit Transfer(_from, _to, _value);
        return true;
    }

    /**
     * @notice Collect gas fees (only gas fee collector)
     */
    function collectGasFee(
        address _from,
        uint256 _amount
    ) public onlyGasFeeCollector {
        require(
            balanceOf[_from] >= _amount,
            "SRC: Insufficient balance for gas fee"
        );
        balanceOf[_from] -= _amount;
        balanceOf[msg.sender] += _amount;
        emit GasFeeCollected(_from, _amount);
        emit Transfer(_from, msg.sender, _amount);
    }

    /**
     * @notice Add liquidity to boost pool (only liquidity pool)
     */
    function addLiquidity(uint256 _amount) public {
        require(balanceOf[msg.sender] >= _amount, "SRC: Insufficient balance");
        require(isLiquidityPool[msg.sender], "SRC: Not a liquidity pool");
        // Liquidity pool logic can be extended here
        emit LiquidityAdded(msg.sender, _amount);
    }

    /**
     * @notice Bridge deposit (only bridge contract)
     */
    function bridgeDeposit(
        address _from,
        uint256 _amount,
        string memory _targetChain
    ) public onlyBridge {
        require(balanceOf[_from] >= _amount, "SRC: Insufficient balance");
        balanceOf[_from] -= _amount;
        // Tokens are locked in bridge contract
        emit BridgeDeposit(_from, _amount, _targetChain);
    }

    /**
     * @notice Bridge withdrawal (only bridge contract)
     */
    function bridgeWithdraw(address _to, uint256 _amount) public onlyBridge {
        balanceOf[_to] += _amount;
        emit Transfer(address(this), _to, _amount);
    }

    /**
     * @notice Grant admin role
     */
    function grantAdmin(address _account) public onlyAdmin {
        isAdmin[_account] = true;
        emit RoleGranted(_account, "admin");
    }

    /**
     * @notice Grant gas fee collector role
     */
    function grantGasFeeCollector(address _account) public onlyAdmin {
        isGasFeeCollector[_account] = true;
        emit RoleGranted(_account, "gasFeeCollector");
    }

    /**
     * @notice Grant liquidity pool role
     */
    function grantLiquidityPool(address _account) public onlyAdmin {
        isLiquidityPool[_account] = true;
        emit RoleGranted(_account, "liquidityPool");
    }

    /**
     * @notice Grant bridge contract role
     */
    function grantBridgeContract(address _account) public onlyAdmin {
        isBridgeContract[_account] = true;
        emit RoleGranted(_account, "bridgeContract");
    }

    /**
     * @notice Revoke admin role
     */
    function revokeAdmin(address _account) public onlyAdmin {
        isAdmin[_account] = false;
        emit RoleRevoked(_account, "admin");
    }

    /**
     * @notice Mint new tokens (only admin)
     */
    function mint(address _to, uint256 _amount) public onlyAdmin {
        totalSupply += _amount;
        balanceOf[_to] += _amount;
        emit Transfer(address(0), _to, _amount);
    }

    /**
     * @notice Burn tokens
     */
    function burn(uint256 _amount) public {
        require(balanceOf[msg.sender] >= _amount, "SRC: Insufficient balance");
        balanceOf[msg.sender] -= _amount;
        totalSupply -= _amount;
        emit Transfer(msg.sender, address(0), _amount);
    }
}
