// SPDX-License-Identifier: MIT
pragma solidity ^0.8.14;

import "./LibDiamond.sol";

interface IOwnership {
    function transferOwnership(address _newOwner) external;
    function owner() external view returns (address owner_);
}

contract OwnershipFacet is IOwnership {
    function transferOwnership(address _newOwner) external override {
        LibDiamond.enforceIsContractOwner();
        require(_newOwner != address(0), "OwnershipFacet: New owner is the zero address");
        address oldOwner = LibDiamond.contractOwner();
        LibDiamond.setContractOwner(_newOwner);
        emit LibDiamond.OwnershipTransferred(oldOwner, _newOwner);
    }

    function owner() external view override returns (address owner_) {
        return LibDiamond.contractOwner();
    }
}