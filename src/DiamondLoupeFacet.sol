// SPDX-License-Identifier: MIT
pragma solidity ^0.8.14;

import "./LibDiamond.sol";

interface IDiamondLoupe {
    struct Facet {
        address facetAddress;
        bytes4[] functionSelectors;
    }

    function facets() external view returns (Facet[] memory facets_);
    function facetFunctionSelectors(address _facet) external view returns (bytes4[] memory functionSelectors_);
    function facetAddresses() external view returns (address[] memory facetAddresses_);
    function facetAddress(bytes4 _functionSelector) external view returns (address facetAddress_);
}

contract DiamondLoupeFacet is IDiamondLoupe {
    function facets() external view override returns (Facet[] memory facets_) {
        LibDiamond.DiamondStorage storage ds = LibDiamond.diamondStorage();
        facets_ = new Facet[](ds.facetAddresses.length);
        for (uint256 i; i < ds.facetAddresses.length; i++) {
            address facetAddress_ = ds.facetAddresses[i];
            facets_[i].facetAddress = facetAddress_;
            facets_[i].functionSelectors = new bytes4[](32); // Arbitrary max size
            uint256 selectorCount;
            for (uint256 selectorIndex; selectorIndex < 32; selectorIndex++) {
                bytes4 selector = bytes4(uint32(selectorIndex));
                if (ds.facetFunctionSelectors[facetAddress_][selector]) {
                    facets_[i].functionSelectors[selectorCount] = selector;
                    selectorCount++;
                }
            }
            bytes4[] memory actualSelectors = new bytes4[](selectorCount);
            for (uint256 j; j < selectorCount; j++) {
                actualSelectors[j] = facets_[i].functionSelectors[j];
            }
            facets_[i].functionSelectors = actualSelectors;
        }
    }

    function facetFunctionSelectors(address _facet) external view override returns (bytes4[] memory functionSelectors_) {
        LibDiamond.DiamondStorage storage ds = LibDiamond.diamondStorage();
        functionSelectors_ = new bytes4[](32); // Arbitrary max size
        uint256 selectorCount;
        for (uint256 selectorIndex; selectorIndex < 32; selectorIndex++) {
            bytes4 selector = bytes4(uint32(selectorIndex));
            if (ds.facetFunctionSelectors[_facet][selector]) {
                functionSelectors_[selectorCount] = selector;
                selectorCount++;
            }
        }
        bytes4[] memory actualSelectors = new bytes4[](selectorCount);
        for (uint256 i; i < selectorCount; i++) {
            actualSelectors[i] = functionSelectors_[i];
        }
        return actualSelectors;
    }

    function facetAddresses() external view override returns (address[] memory facetAddresses_) {
        return LibDiamond.diamondStorage().facetAddresses;
    }

    function facetAddress(bytes4 _functionSelector) external view override returns (address facetAddress_) {
        return LibDiamond.diamondStorage().selectorToFacet[_functionSelector].facetAddress;
    }
}