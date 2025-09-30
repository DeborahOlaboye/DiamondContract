// SPDX-License-Identifier: MIT
pragma solidity ^0.8.14;

library ERC20Storage {
    struct Layout {
        string name;
        string symbol;
        uint8 decimals;
        uint256 totalSupply;
        mapping(address => uint256) balances;
        mapping(address => mapping(address => uint256)) allowances;
    }

    bytes32 constant STORAGE_POSITION = keccak256("erc20.storage");

    function layout() internal pure returns (Layout storage l) {
        bytes32 position = STORAGE_POSITION;
        assembly {
            l.slot := position
        }
    }
}

contract ERC20Facet {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function initializeERC20(string memory name_, string memory symbol_, uint8 decimals_) external {
        ERC20Storage.Layout storage l = ERC20Storage.layout();
        require(bytes(l.name).length == 0, "ERC20Facet: Already initialized");
        l.name = name_;
        l.symbol = symbol_;
        l.decimals = decimals_;
    }

    function name() external view returns (string memory) {
        return ERC20Storage.layout().name;
    }

    function symbol() external view returns (string memory) {
        return ERC20Storage.layout().symbol;
    }

    function decimals() external view returns (uint8) {
        return ERC20Storage.layout().decimals;
    }

    function totalSupply() external view returns (uint256) {
        return ERC20Storage.layout().totalSupply;
    }

    function balanceOf(address account) external view returns (uint256) {
        return ERC20Storage.layout().balances[account];
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        address owner = msg.sender;
        _transfer(owner, to, amount);
        return true;
    }

    function allowance(address owner, address spender) external view returns (uint256) {
        return ERC20Storage.layout().allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        address owner = msg.sender;
        _approve(owner, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        address spender = msg.sender;
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function mint(address to, uint256 amount) public {
        require(to != address(0), "ERC20: Mint to the zero address");
        ERC20Storage.Layout storage l = ERC20Storage.layout();
        l.totalSupply += amount;
        l.balances[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: Transfer from the zero address");
        require(to != address(0), "ERC20: Transfer to the zero address");
        ERC20Storage.Layout storage l = ERC20Storage.layout();
        require(l.balances[from] >= amount, "ERC20: Transfer amount exceeds balance");
        l.balances[from] -= amount;
        l.balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: Approve from the zero address");
        require(spender != address(0), "ERC20: Approve to the zero address");
        ERC20Storage.layout().allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = ERC20Storage.layout().allowances[owner][spender];
        require(currentAllowance >= amount, "ERC20: Insufficient allowance");
        _approve(owner, spender, currentAllowance - amount);
    }
}