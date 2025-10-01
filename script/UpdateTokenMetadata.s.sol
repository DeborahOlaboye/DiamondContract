// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "../src/Diamond.sol";
import "../src/ERC20Facet.sol";
import "../src/TokenURIFacet.sol";
import "../src/DiamondLoupeFacet.sol";

contract UpdateTokenMetadata is Script {
    function run() external {
        vm.startBroadcast();

        address diamond = 0xb3aB1F9273c9fe4E091ec57301DbBdf2B0F1cc68; 
        _updateERC20(diamond, "Ambience", "AMB");
        _updateTokenURI(diamond);

        vm.stopBroadcast();

        console.log("New ERC20Facet deployed at:", address(new ERC20Facet()));
        console.log("New TokenURIFacet deployed at:", address(new TokenURIFacet()));
    }

    function _updateERC20(address diamond, string memory newName, string memory newSymbol) internal {
        ERC20Facet newERC20 = new ERC20Facet();

        // ERC20 selectors
        bytes4[] memory selectors = new bytes4[](10);
        selectors[0] = ERC20Facet.name.selector;
        selectors[1] = ERC20Facet.symbol.selector;
        selectors[2] = ERC20Facet.decimals.selector;
        selectors[3] = ERC20Facet.totalSupply.selector;
        selectors[4] = ERC20Facet.balanceOf.selector;
        selectors[5] = ERC20Facet.transfer.selector;
        selectors[6] = ERC20Facet.allowance.selector;
        selectors[7] = ERC20Facet.approve.selector;
        selectors[8] = ERC20Facet.transferFrom.selector;
        selectors[9] = ERC20Facet.updateTokenMetadata.selector;

        IDiamondLoupe loupe = IDiamondLoupe(diamond);
        bytes4[] memory addTmp = new bytes4[](10);
        bytes4[] memory repTmp = new bytes4[](10);
        uint256 addN;
        uint256 repN;
        for (uint256 i; i < selectors.length; i++) {
            if (loupe.facetAddress(selectors[i]) == address(0)) {
                addTmp[addN] = selectors[i];
                addN++;
            } else {
                repTmp[repN] = selectors[i];
                repN++;
            }
        }

        bytes4[] memory add = new bytes4[](addN);
        for (uint256 a; a < addN; a++) add[a] = addTmp[a];
        bytes4[] memory rep = new bytes4[](repN);
        for (uint256 r; r < repN; r++) rep[r] = repTmp[r];

        uint256 nCuts;
        if (addN > 0) nCuts++;
        if (repN > 0) nCuts++;
        if (nCuts == 0) {
            bytes memory onlyInit = abi.encodeWithSignature(
                "updateTokenMetadata(string,string)",
                newName,
                newSymbol
            );
            IDiamondCut(diamond).diamondCut(new IDiamondCut.FacetCut[](0), address(newERC20), onlyInit);
            return;
        }

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](nCuts);
        uint256 idx;
        if (addN > 0) {
            cuts[idx] = IDiamondCut.FacetCut({
                facetAddress: address(newERC20),
                action: IDiamondCut.FacetCutAction.Add,
                functionSelectors: add
            });
            idx++;
        }
        if (repN > 0) {
            cuts[idx] = IDiamondCut.FacetCut({
                facetAddress: address(newERC20),
                action: IDiamondCut.FacetCutAction.Replace,
                functionSelectors: rep
            });
            idx++;
        }

        bytes memory initCalldata = abi.encodeWithSignature(
            "updateTokenMetadata(string,string)",
            newName,
            newSymbol
        );
        IDiamondCut(diamond).diamondCut(cuts, address(newERC20), initCalldata);
    }

    function _updateTokenURI(address diamond) internal {
        TokenURIFacet newTokenURI = new TokenURIFacet();
        bytes4[] memory sels = new bytes4[](1);
        sels[0] = TokenURIFacet.tokenURI.selector;
        bool exists = IDiamondLoupe(diamond).facetAddress(sels[0]) != address(0);
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(newTokenURI),
            action: exists ? IDiamondCut.FacetCutAction.Replace : IDiamondCut.FacetCutAction.Add,
            functionSelectors: sels
        });
        IDiamondCut(diamond).diamondCut(cuts, address(0), "");
    }
}