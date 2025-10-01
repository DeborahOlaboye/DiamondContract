// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Script.sol";
import "../src/Diamond.sol";
import "../src/DiamondCutFacet.sol";
import "../src/DiamondLoupeFacet.sol"; // IDiamondLoupe
import "../src/ERC20Facet.sol";
import "../src/SwapFacet.sol";
import "../src/MultiSigFacet.sol";
import "../src/TokenURIFacet.sol";

contract UpgradeDiamond is Script {
    function run() external {
        vm.startBroadcast();

        address diamond = 0xb3aB1F9273c9fe4E091ec57301DbBdf2B0F1cc68;
        _upgradeERC20(diamond);
        _upgradeSwap(diamond);
        _upgradeMultiSig(diamond);
        _upgradeTokenURI(diamond);

        vm.stopBroadcast();
    }

    function _upgradeERC20(address diamond) internal {
        ERC20Facet newERC20Facet = new ERC20Facet();
        bytes4[] memory erc20Selectors = new bytes4[](9);
        erc20Selectors[0] = ERC20Facet.name.selector;
        erc20Selectors[1] = ERC20Facet.symbol.selector;
        erc20Selectors[2] = ERC20Facet.decimals.selector;
        erc20Selectors[3] = ERC20Facet.totalSupply.selector;
        erc20Selectors[4] = ERC20Facet.balanceOf.selector;
        erc20Selectors[5] = ERC20Facet.transfer.selector;
        erc20Selectors[6] = ERC20Facet.allowance.selector;
        erc20Selectors[7] = ERC20Facet.approve.selector;
        erc20Selectors[8] = ERC20Facet.transferFrom.selector;
        IDiamondCut.FacetCut[] memory erc20Cuts = new IDiamondCut.FacetCut[](1);
        erc20Cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(newERC20Facet),
            action: IDiamondCut.FacetCutAction.Replace,
            functionSelectors: erc20Selectors
        });
        IDiamondCut(diamond).diamondCut(erc20Cuts, address(0), "");
    }

    function _upgradeSwap(address diamond) internal {
        SwapFacet swapFacet = new SwapFacet();
        bytes4[] memory swapSelectors = new bytes4[](3);
        swapSelectors[0] = SwapFacet.swapETHForTokens.selector;
        swapSelectors[1] = SwapFacet.withdrawETH.selector;
        swapSelectors[2] = SwapFacet.getETHBalance.selector;
        IDiamondLoupe loupe = IDiamondLoupe(diamond);
        bytes4[] memory addTmp = new bytes4[](3);
        bytes4[] memory repTmp = new bytes4[](3);
        uint256 a; uint256 r;
        for (uint256 i; i < swapSelectors.length; i++) {
            if (loupe.facetAddress(swapSelectors[i]) == address(0)) addTmp[a++] = swapSelectors[i];
            else repTmp[r++] = swapSelectors[i];
        }
        uint256 n; if (a>0) n++; if (r>0) n++;
        if (n==0) return;
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](n);
        uint256 idx;
        if (a>0) {
            bytes4[] memory addSels = new bytes4[](a);
            for (uint256 i2; i2<a; i2++) addSels[i2] = addTmp[i2];
            cuts[idx++] = IDiamondCut.FacetCut({
                facetAddress: address(swapFacet),
                action: IDiamondCut.FacetCutAction.Add,
                functionSelectors: addSels
            });
        }
        if (r>0) {
            bytes4[] memory repSels = new bytes4[](r);
            for (uint256 j2; j2<r; j2++) repSels[j2] = repTmp[j2];
            cuts[idx++] = IDiamondCut.FacetCut({
                facetAddress: address(swapFacet),
                action: IDiamondCut.FacetCutAction.Replace,
                functionSelectors: repSels
            });
        }
        IDiamondCut(diamond).diamondCut(cuts, address(0), "");
    }

    function _upgradeMultiSig(address diamond) internal {
        MultiSigFacet multiSigFacet = new MultiSigFacet();
        bytes4[] memory msSelectors = new bytes4[](6);
        msSelectors[0] = MultiSigFacet.initializeMultiSig.selector;
        msSelectors[1] = MultiSigFacet.submitProposal.selector;
        msSelectors[2] = MultiSigFacet.signProposal.selector;
        msSelectors[3] = MultiSigFacet.executeProposal.selector;
        msSelectors[4] = MultiSigFacet.getSigners.selector;
        msSelectors[5] = MultiSigFacet.getRequiredSignatures.selector;
        IDiamondLoupe loupe = IDiamondLoupe(diamond);
        bytes4[] memory addTmp = new bytes4[](msSelectors.length);
        bytes4[] memory repTmp = new bytes4[](msSelectors.length);
        uint256 a; uint256 r;
        for (uint256 i; i < msSelectors.length; i++) {
            if (loupe.facetAddress(msSelectors[i]) == address(0)) addTmp[a++] = msSelectors[i];
            else repTmp[r++] = msSelectors[i];
        }
        uint256 n; if (a>0) n++; if (r>0) n++;
        if (n>0) {
            IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](n);
            uint256 idx;
            if (a>0) {
                bytes4[] memory addSels = new bytes4[](a);
                for (uint256 i2; i2<a; i2++) addSels[i2] = addTmp[i2];
                cuts[idx++] = IDiamondCut.FacetCut({
                    facetAddress: address(multiSigFacet),
                    action: IDiamondCut.FacetCutAction.Add,
                    functionSelectors: addSels
                });
            }
            if (r>0) {
                bytes4[] memory repSels = new bytes4[](r);
                for (uint256 j2; j2<r; j2++) repSels[j2] = repTmp[j2];
                cuts[idx++] = IDiamondCut.FacetCut({
                    facetAddress: address(multiSigFacet),
                    action: IDiamondCut.FacetCutAction.Replace,
                    functionSelectors: repSels
                });
            }
            IDiamondCut(diamond).diamondCut(cuts, address(0), "");
        }
        // Initialize multisig via direct call if not already initialized
        address[] memory existing = MultiSigFacet(address(diamond)).getSigners();
        if (existing.length == 0) {
            address[] memory signers = new address[](3);
            signers[0] = msg.sender;
            signers[1] = address(0x123);
            signers[2] = address(0x456);
            MultiSigFacet(address(diamond)).initializeMultiSig(signers, 2);
        }
    }

    function _upgradeTokenURI(address diamond) internal {
        TokenURIFacet tokenURIFacet = new TokenURIFacet();
        bytes4[] memory uriSel = new bytes4[](1);
        uriSel[0] = TokenURIFacet.tokenURI.selector;
        bool exists = IDiamondLoupe(diamond).facetAddress(uriSel[0]) != address(0);
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(tokenURIFacet),
            action: exists ? IDiamondCut.FacetCutAction.Replace : IDiamondCut.FacetCutAction.Add,
            functionSelectors: uriSel
        });
        IDiamondCut(diamond).diamondCut(cuts, address(0), "");
    }
}