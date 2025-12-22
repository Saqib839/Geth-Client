// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title SRC Bridge
 * @notice Bridge contract for native SRC token to other chains (XDC Mainnet, Ethereum, BSC, Polygon)
 * @dev Works with native SRC token (msg.value) instead of ERC20
 */
contract SRCBridge {
    address public treasury;
    address public admin;

    // Bridge state
    mapping(bytes32 => bool) public processedDeposits;
    mapping(address => uint256) public lockedBalances;
    uint256 public totalLocked;

    // Target chains
    enum TargetChain {
        XDC_MAINNET,
        ETHEREUM,
        BSC,
        POLYGON
    }

    // Events
    event Deposit(
        address indexed from,
        uint256 amount,
        TargetChain targetChain,
        bytes32 depositId,
        uint256 timestamp
    );

    event Withdrawal(
        address indexed to,
        uint256 amount,
        TargetChain sourceChain,
        bytes32 depositId,
        uint256 timestamp
    );

    event BridgeInitialized(address indexed treasury);
    event AdminTransferred(address indexed oldAdmin, address indexed newAdmin);
    event BridgeStatusChanged(bool active);

    bool public bridgeActive;

    modifier onlyAdmin() {
        require(msg.sender == admin, "SRCBridge: Not admin");
        _;
    }

    modifier bridgeActiveCheck() {
        require(bridgeActive, "SRCBridge: Bridge is not active");
        _;
    }

    /**
     * @notice Initialize bridge with treasury address
     * @param _treasury Treasury wallet address for managing bridge funds
     */
    constructor(address _treasury) {
        require(_treasury != address(0), "SRCBridge: Invalid treasury address");
        treasury = _treasury;
        admin = msg.sender;
        bridgeActive = true;
        emit BridgeInitialized(_treasury);
    }

    /**
     * @notice Deposit native SRC tokens to bridge to another chain
     * @param _targetChain Target chain (XDC_MAINNET, ETHEREUM, BSC, POLYGON)
     */
    function deposit(
        TargetChain _targetChain
    ) public payable bridgeActiveCheck {
        require(msg.value > 0, "SRCBridge: Amount must be greater than 0");

        // Generate unique deposit ID
        bytes32 depositId = keccak256(
            abi.encodePacked(
                msg.sender,
                msg.value,
                _targetChain,
                block.timestamp,
                block.number,
                blockhash(block.number - 1)
            )
        );

        require(!processedDeposits[depositId], "SRCBridge: Duplicate deposit");

        // Lock tokens in bridge
        processedDeposits[depositId] = true;
        lockedBalances[msg.sender] += msg.value;
        totalLocked += msg.value;

        emit Deposit(
            msg.sender,
            msg.value,
            _targetChain,
            depositId,
            block.timestamp
        );
    }

    /**
     * @notice Withdraw tokens from another chain (admin only)
     * @param _to Recipient address
     * @param _amount Amount to withdraw
     * @param _sourceChain Source chain
     * @param _depositId Deposit ID from source chain
     */
    function withdraw(
        address payable _to,
        uint256 _amount,
        TargetChain _sourceChain,
        bytes32 _depositId
    ) public onlyAdmin bridgeActiveCheck {
        require(_to != address(0), "SRCBridge: Invalid recipient");
        require(_amount > 0, "SRCBridge: Amount must be greater than 0");
        require(!processedDeposits[_depositId], "SRCBridge: Already processed");
        require(
            address(this).balance >= _amount,
            "SRCBridge: Insufficient bridge balance"
        );

        // Mark as processed
        processedDeposits[_depositId] = true;

        // Transfer native SRC tokens
        (bool success, ) = _to.call{value: _amount}("");
        require(success, "SRCBridge: Transfer failed");

        emit Withdrawal(
            _to,
            _amount,
            _sourceChain,
            _depositId,
            block.timestamp
        );
    }

    /**
     * @notice Get locked balance for an address
     * @param _user User address
     * @return Locked balance amount
     */
    function getLockedBalance(address _user) public view returns (uint256) {
        return lockedBalances[_user];
    }

    /**
     * @notice Check if deposit is processed
     * @param _depositId Deposit ID to check
     * @return True if processed
     */
    function isDepositProcessed(bytes32 _depositId) public view returns (bool) {
        return processedDeposits[_depositId];
    }

    /**
     * @notice Get total bridge balance
     * @return Total native SRC locked in bridge
     */
    function getBridgeBalance() public view returns (uint256) {
        return address(this).balance;
    }

    /**
     * @notice Toggle bridge active status
     * @param _active New bridge status
     */
    function setBridgeActive(bool _active) public onlyAdmin {
        bridgeActive = _active;
        emit BridgeStatusChanged(_active);
    }

    /**
     * @notice Transfer admin role
     * @param _newAdmin New admin address
     */
    function transferAdmin(address _newAdmin) public onlyAdmin {
        require(_newAdmin != address(0), "SRCBridge: Invalid admin");
        address oldAdmin = admin;
        admin = _newAdmin;
        emit AdminTransferred(oldAdmin, _newAdmin);
    }

    /**
     * @notice Update treasury address
     * @param _newTreasury New treasury address
     */
    function updateTreasury(address _newTreasury) public onlyAdmin {
        require(_newTreasury != address(0), "SRCBridge: Invalid treasury");
        treasury = _newTreasury;
    }

    /**
     * @notice Emergency withdraw (admin only)
     * @param _to Recipient address
     * @param _amount Amount to withdraw
     */
    function emergencyWithdraw(
        address payable _to,
        uint256 _amount
    ) public onlyAdmin {
        require(_to != address(0), "SRCBridge: Invalid recipient");
        require(
            address(this).balance >= _amount,
            "SRCBridge: Insufficient balance"
        );

        (bool success, ) = _to.call{value: _amount}("");
        require(success, "SRCBridge: Transfer failed");
    }

    /**
     * @notice Get chain name for logging
     * @param _chain Target chain enum
     * @return Chain name string
     */
    function getChainName(
        TargetChain _chain
    ) public pure returns (string memory) {
        if (_chain == TargetChain.XDC_MAINNET) {
            return "XDC_MAINNET";
        } else if (_chain == TargetChain.ETHEREUM) {
            return "ETHEREUM";
        } else if (_chain == TargetChain.BSC) {
            return "BSC";
        } else {
            return "POLYGON";
        }
    }

    /**
     * @notice Receive function to accept native SRC tokens
     */
    receive() external payable {
        // Allow direct transfers to bridge
    }

    /**
     * @notice Fallback function
     */
    fallback() external payable {
        revert("SRCBridge: Invalid function call");
    }
}
