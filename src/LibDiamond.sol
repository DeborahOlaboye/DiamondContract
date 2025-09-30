// SPDX-License-Identifier: MIT
pragma solidity ^0.8.14;

library LibDiamond {
    bytes32 constant DIAMOND_STORAGE_POSITION = keccak256("diamond.standard.diamond.storage");

    struct FacetAddressAndSelectorPosition {
        address facetAddress;
        uint16 selectorPosition;
    }

    struct DiamondStorage {
        mapping(bytes4 => FacetAddressAndSelectorPosition) selectorToFacet;
        mapping(address => mapping(bytes4 => bool)) facetFunctionSelectors;
        address[] facetAddresses;
        mapping(address => bool) isFacet;
        address contractOwner;
    }

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly {
            ds.slot := position
        }
    }

    function setContractOwner(address _newOwner) internal {
        DiamondStorage storage ds = diamondStorage();
        ds.contractOwner = _newOwner;
    }

    function contractOwner() internal view returns (address) {
        return diamondStorage().contractOwner;
    }

    function enforceIsContractOwner() internal view {
        require(msg.sender == diamondStorage().contractOwner, "LibDiamond: Must be contract owner");
    }

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    event DiamondCut(IDiamondCut.FacetCut[] _diamondCut, address _init, bytes _calldata);

    function diamondCut(
        IDiamondCut.FacetCut[] memory _diamondCut,
        address _init,
        bytes memory _calldata
    ) internal {
        for (uint256 facetIndex; facetIndex < _diamondCut.length; facetIndex++) {
            IDiamondCut.FacetCutAction action = _diamondCut[facetIndex].action;
            require(action == IDiamondCut.FacetCutAction.Add || action == IDiamondCut.FacetCutAction.Replace || action == IDiamondCut.FacetCutAction.Remove, "LibDiamond: Invalid action");

            address facetAddress = _diamondCut[facetIndex].facetAddress;
            bytes4[] memory functionSelectors = _diamondCut[facetIndex].functionSelectors;

            DiamondStorage storage ds = diamondStorage();

            if (action == IDiamondCut.FacetCutAction.Add) {
                addFacet(ds, facetAddress, functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Replace) {
                replaceFacet(ds, facetAddress, functionSelectors);
            } else {
                removeFacet(ds, facetAddress, functionSelectors);
            }
        }
        emit DiamondCut(_diamondCut, _init, _calldata);
        initializeDiamondCut(_init, _calldata);
    }

    function addFacet(DiamondStorage storage ds, address _facetAddress, bytes4[] memory _functionSelectors) internal {
        require(_facetAddress != address(0), "LibDiamond: Add facet can't be address(0)");
        require(_functionSelectors.length > 0, "LibDiamond: No selectors in facet to cut");
        ds.isFacet[_facetAddress] = true;
        if (!containsFacet(ds.facetAddresses, _facetAddress)) {
            ds.facetAddresses.push(_facetAddress);
        }
        for (uint256 selectorIndex; selectorIndex < _functionSelectors.length; selectorIndex++) {
            bytes4 selector = _functionSelectors[selectorIndex];
            require(ds.selectorToFacet[selector].facetAddress == address(0), "LibDiamond: Add selector already exists");
            ds.selectorToFacet[selector] = FacetAddressAndSelectorPosition(_facetAddress, uint16(ds.facetFunctionSelectors[_facetAddress][selector] ? 0 : ds.facetAddresses.length));
            ds.facetFunctionSelectors[_facetAddress][selector] = true;
        }
    }

    function replaceFacet(DiamondStorage storage ds, address _facetAddress, bytes4[] memory _functionSelectors) internal {
        require(_facetAddress != address(0), "LibDiamond: Replace facet can't be address(0)");
        require(_functionSelectors.length > 0, "LibDiamond: No selectors in facet to cut");
        for (uint256 selectorIndex; selectorIndex < _functionSelectors.length; selectorIndex++) {
            bytes4 selector = _functionSelectors[selectorIndex];
            address oldFacetAddress = ds.selectorToFacet[selector].facetAddress;
            require(oldFacetAddress != address(0), "LibDiamond: Can't replace non-existent selector");
            require(oldFacetAddress != _facetAddress, "LibDiamond: Can't replace with same facet");
            ds.selectorToFacet[selector].facetAddress = _facetAddress;
            ds.facetFunctionSelectors[oldFacetAddress][selector] = false;
            ds.facetFunctionSelectors[_facetAddress][selector] = true;
        }
        ds.isFacet[_facetAddress] = true;
        if (!containsFacet(ds.facetAddresses, _facetAddress)) {
            ds.facetAddresses.push(_facetAddress);
        }
    }

    function removeFacet(DiamondStorage storage ds, address _facetAddress, bytes4[] memory _functionSelectors) internal {
        require(_facetAddress != address(0), "LibDiamond: Remove facet can't be address(0)");
        require(_functionSelectors.length > 0, "LibDiamond: No selectors in facet to cut");
        for (uint256 selectorIndex; selectorIndex < _functionSelectors.length; selectorIndex++) {
            bytes4 selector = _functionSelectors[selectorIndex];
            address oldFacetAddress = ds.selectorToFacet[selector].facetAddress;
            require(oldFacetAddress == _facetAddress, "LibDiamond: Selector not found in facet");
            ds.selectorToFacet[selector].facetAddress = address(0);
            ds.facetFunctionSelectors[_facetAddress][selector] = false;
        }
        bool hasSelectors;
        for (uint256 i; i < ds.facetAddresses.length; i++) {
            if (ds.facetAddresses[i] == _facetAddress) {
                for (uint256 j; j < 32; j++) {
                    if (ds.facetFunctionSelectors[_facetAddress][bytes4(uint32(j))] == true) {
                        hasSelectors = true;
                        break;
                    }
                }
                if (!hasSelectors) {
                    ds.isFacet[_facetAddress] = false;
                    ds.facetAddresses[i] = ds.facetAddresses[ds.facetAddresses.length - 1];
                    ds.facetAddresses.pop();
                }
                break;
            }
        }
    }

    function containsFacet(address[] storage facetAddresses, address _facetAddress) internal view returns (bool) {
        for (uint256 i; i < facetAddresses.length; i++) {
            if (facetAddresses[i] == _facetAddress) {
                return true;
            }
        }
        return false;
    }

    function initializeDiamondCut(address _init, bytes memory _calldata) internal {
        if (_init == address(0)) {
            return;
        }
        (bool success, bytes memory error) = _init.delegatecall(_calldata);
        if (!success) {
            if (error.length > 0) {
                assembly {
                    let returndata_size := mload(error)
                    revert(add(32, error), returndata_size)
                }
            } else {
                revert("LibDiamond: _init function reverted");
            }
        }
    }
}

interface IDiamondCut {
    enum FacetCutAction { Add, Replace, Remove }

    struct FacetCut {
        address facetAddress;
        FacetCutAction action;
        bytes4[] functionSelectors;
    }

    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external;
}