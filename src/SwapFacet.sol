// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./LibDiamond.sol";
import "./ERC20Facet.sol";

contract SwapFacet {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event TokensPurchased(address indexed buyer, uint256 ethAmount, uint256 tokenAmount);

    uint256 public constant TOKENS_PER_ETH = 1000 * 10**18;

    function swapETHForTokens() external payable {
        require(msg.value > 0, "SwapFacet: Must send ETH");
        ERC20Storage.Layout storage l = ERC20Storage.layout();
        uint256 tokenAmount = msg.value * TOKENS_PER_ETH / 1 ether;
        require(tokenAmount > 0, "SwapFacet: Token amount must be greater than 0");

        l.totalSupply += tokenAmount;
        l.balances[msg.sender] += tokenAmount;
        emit Transfer(address(0), msg.sender, tokenAmount);
        emit TokensPurchased(msg.sender, msg.value, tokenAmount);
    }

    function withdrawETH(address payable recipient) external {
        LibDiamond.enforceIsContractOwner();
        uint256 balance = address(this).balance;
        require(balance > 0, "SwapFacet: No ETH to withdraw");
        recipient.transfer(balance);
    }

    function getETHBalance() external view returns (uint256) {
        return address(this).balance;
    }
}