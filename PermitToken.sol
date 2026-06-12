// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PermitToken
/// @notice Fixed-supply ERC-20 style token with EIP-2612 gasless approvals.
/// @dev Self-contained: no imports or external dependencies.
contract PermitToken {
    string public name;
    string public symbol;
    uint8 public constant decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    mapping(address => uint256) public nonces;

    address public owner;
    bool private _entered;

    bytes32 public constant PERMIT_TYPEHASH = keccak256(
        "Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"
    );
    bytes32 public constant DOMAIN_TYPEHASH = keccak256(
        "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
    );
    bytes32 public immutable DOMAIN_SEPARATOR;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error ZeroAddress();
    error InsufficientBalance();
    error InsufficientAllowance();
    error DeadlineExpired();
    error InvalidSignature();
    error Reentrancy();
    error NotOwner();

    constructor(string memory tokenName, string memory tokenSymbol, uint256 supply) {
        if (supply == 0) revert InsufficientBalance();
        name = tokenName;
        symbol = tokenSymbol;
        owner = msg.sender;
        totalSupply = supply;
        balanceOf[msg.sender] = supply;
        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                DOMAIN_TYPEHASH,
                keccak256(bytes(tokenName)),
                keccak256(bytes("1")),
                block.chainid,
                address(this)
            )
        );
        emit Transfer(address(0), msg.sender, supply);
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier nonReentrant() {
        if (_entered) revert Reentrancy();
        _entered = true;
        _;
        _entered = false;
    }

    function transfer(address to, uint256 value) external nonReentrant returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) external returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external nonReentrant returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        if (allowed != type(uint256).max) {
            if (allowed < value) revert InsufficientAllowance();
            allowance[from][msg.sender] = allowed - value;
            emit Approval(from, msg.sender, allowed - value);
        }
        _transfer(from, to, value);
        return true;
    }

    /// @notice Approve via an EIP-712 signature instead of msg.sender.
    function permit(
        address permitOwner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        if (block.timestamp > deadline) revert DeadlineExpired();
        if (v != 27 && v != 28) revert InvalidSignature();
        if (uint256(s) > 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0) revert InvalidSignature();
        uint256 nonce = nonces[permitOwner];
        bytes32 structHash = keccak256(
            abi.encode(PERMIT_TYPEHASH, permitOwner, spender, value, nonce, deadline)
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash));
        address recovered = ecrecover(digest, v, r, s);
        if (recovered == address(0) || recovered != permitOwner) revert InvalidSignature();
        nonces[permitOwner] = nonce + 1;
        _approve(permitOwner, spender, value);
    }

    /// @notice Batch read allowances for a fixed spender.
    function batchAllowance(
        address[] calldata holders,
        address spender
    ) external view returns (uint256[] memory values) {
        values = new uint256[](holders.length);
        for (uint256 i = 0; i < holders.length; i++) {
            values[i] = allowance[holders[i]][spender];
        }
    }

    /// @notice Batch read balances.
    function batchBalanceOf(address[] calldata holders) external view returns (uint256[] memory values) {
        values = new uint256[](holders.length);
        for (uint256 i = 0; i < holders.length; i++) {
            values[i] = balanceOf[holders[i]];
        }
    }

    /// @notice Current permit nonce for an owner.
    function permitNonce(address permitOwner) external view returns (uint256) {
        return nonces[permitOwner];
    }

    /// @notice Mint new supply. Restricted to the owner.
    function mint(address to, uint256 value) external onlyOwner nonReentrant {
        if (to == address(0)) revert ZeroAddress();
        totalSupply += value;
        balanceOf[to] += value;
        emit Transfer(address(0), to, value);
    }

    /// @notice Burn tokens from the caller's balance.
    function burn(uint256 value) external nonReentrant {
        uint256 balance = balanceOf[msg.sender];
        if (balance < value) revert InsufficientBalance();
        unchecked { balanceOf[msg.sender] = balance - value; }
        totalSupply -= value;
        emit Transfer(msg.sender, address(0), value);
    }

    /// @notice Transfer ownership.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function _transfer(address from, address to, uint256 value) internal {
        if (from == address(0) || to == address(0)) revert ZeroAddress();
        uint256 balance = balanceOf[from];
        if (balance < value) revert InsufficientBalance();
        unchecked { balanceOf[from] = balance - value; }
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }

    function _approve(address permitOwner, address spender, uint256 value) internal {
        if (permitOwner == address(0) || spender == address(0)) revert ZeroAddress();
        allowance[permitOwner][spender] = value;
        emit Approval(permitOwner, spender, value);
    }
}
