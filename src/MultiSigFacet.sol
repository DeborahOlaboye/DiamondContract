// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./LibDiamond.sol";

library MultiSigStorage {
    struct Layout {
        address[] signers;
        uint256 requiredSignatures;
        mapping(bytes32 => mapping(address => bool)) signatures;
        mapping(bytes32 => uint256) signatureCount;
        mapping(bytes32 => bool) executed;
    }

    bytes32 constant STORAGE_POSITION = keccak256("multisig.storage");

    function layout() internal pure returns (Layout storage l) {
        bytes32 position = STORAGE_POSITION;
        assembly {
            l.slot := position
        }
    }
}

contract MultiSigFacet {
    event ProposalSubmitted(bytes32 indexed proposalId, address proposer, bytes callData);
    event SignatureAdded(bytes32 indexed proposalId, address signer);
    event ProposalExecuted(bytes32 indexed proposalId);

    function initializeMultiSig(address[] memory _signers, uint256 _requiredSignatures) external {
        LibDiamond.enforceIsContractOwner();
        MultiSigStorage.Layout storage ms = MultiSigStorage.layout();
        require(ms.signers.length == 0, "MultiSigFacet: Already initialized");
        require(_signers.length >= _requiredSignatures, "MultiSigFacet: Invalid signers count");
        require(_requiredSignatures > 0, "MultiSigFacet: Required signatures must be greater than 0");
        ms.signers = _signers;
        ms.requiredSignatures = _requiredSignatures;
    }

    function submitProposal(bytes calldata callData) external returns (bytes32) {
        require(isSigner(msg.sender), "MultiSigFacet: Not a signer");
        bytes32 proposalId = keccak256(abi.encode(callData, block.timestamp));
        MultiSigStorage.Layout storage ms = MultiSigStorage.layout();
        require(!ms.executed[proposalId], "MultiSigFacet: Proposal already exists");
        ms.signatures[proposalId][msg.sender] = true;
        ms.signatureCount[proposalId] = 1;
        emit ProposalSubmitted(proposalId, msg.sender, callData);
        return proposalId;
    }

    function signProposal(bytes32 proposalId) external {
        require(isSigner(msg.sender), "MultiSigFacet: Not a signer");
        MultiSigStorage.Layout storage ms = MultiSigStorage.layout();
        require(!ms.executed[proposalId], "MultiSigFacet: Proposal already executed");
        require(!ms.signatures[proposalId][msg.sender], "MultiSigFacet: Already signed");
        ms.signatures[proposalId][msg.sender] = true;
        ms.signatureCount[proposalId]++;
        emit SignatureAdded(proposalId, msg.sender);
    }

    function executeProposal(bytes32 proposalId, address target, bytes calldata callData) external {
        MultiSigStorage.Layout storage ms = MultiSigStorage.layout();
        require(!ms.executed[proposalId], "MultiSigFacet: Proposal already executed");
        require(ms.signatureCount[proposalId] >= ms.requiredSignatures, "MultiSigFacet: Insufficient signatures");
        ms.executed[proposalId] = true;
        (bool success, bytes memory result) = target.call(callData);
        require(success, "MultiSigFacet: Execution failed");
        emit ProposalExecuted(proposalId);
    }

    function isSigner(address account) public view returns (bool) {
        MultiSigStorage.Layout storage ms = MultiSigStorage.layout();
        for (uint256 i = 0; i < ms.signers.length; i++) {
            if (ms.signers[i] == account) return true;
        }
        return false;
    }

    function getSigners() external view returns (address[] memory) {
        return MultiSigStorage.layout().signers;
    }

    function getRequiredSignatures() external view returns (uint256) {
        return MultiSigStorage.layout().requiredSignatures;
    }
}