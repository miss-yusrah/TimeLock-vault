// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {vaultV1} from "./vaultV1.sol";

/// @custom:oz-upgrades-from vaultV1
contract vaultV2 is vaultV1 {
    mapping(address => mapping(uint256 => string)) public vaultNotes;

    event NoteAdded(address indexed user, uint256 indexed vaultId, string note);
    event VaultExtended(address indexed user, uint256 indexed vaultId, uint256 newUnlockTime);

    function version() external pure returns (uint256) {
        return 2;
    }

    function addNote(uint256 vaultId, string calldata note) external {
        require(vaultId < vaults[msg.sender].length, "Invalid vault ID");
        vaultNotes[msg.sender][vaultId] = note;
        emit NoteAdded(msg.sender, vaultId, note);
    }

    function getNote(address user, uint256 vaultId) external view returns (string memory) {
        return vaultNotes[user][vaultId];
    }

    function extendVault(uint256 vaultId, uint256 newUnlockTime) external {
        require(vaultId < vaults[msg.sender].length, "Invalid vault ID");
        Vault storage v = vaults[msg.sender][vaultId];
        require(v.active, "Vault not active");
        require(newUnlockTime > v.unlockTime, "New time must be later");
        
        v.unlockTime = newUnlockTime;
        emit VaultExtended(msg.sender, vaultId, newUnlockTime);
    }
}