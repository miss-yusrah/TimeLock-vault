// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test, console} from "forge-std/Test.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {vaultV1} from "../src/vaultV1.sol";

contract VaultV1Test is Test {
    vaultV1 public vault;
    address internal user1;
    address internal user2;

    uint256 constant ONE_DAY = 1 days;
    uint256 constant DEPOSIT_AMOUNT = 1 ether;

    function setUp() public {
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        
        vm.deal(user1, 100 ether);
        vm.deal(user2, 100 ether);
        
        address proxy = Upgrades.deployUUPSProxy(
            "vaultV1.sol:vaultV1",
            abi.encodeCall(vaultV1.initialize, (address(this)))
        );
        vault = vaultV1(payable(proxy));
    }

    function test_deposit() public {
        uint256 unlockTime = block.timestamp + ONE_DAY;
        
        vm.prank(user1);
        uint256 vaultId = vault.deposit{value: DEPOSIT_AMOUNT}(unlockTime);

        assertEq(vaultId, 0);
        
        (uint256 balance, uint256 unlockT, bool active, bool isUnlocked) = vault.getVault(user1, 0);
        assertEq(balance, DEPOSIT_AMOUNT);
        assertEq(unlockT, unlockTime);
        assertTrue(active);
        assertFalse(isUnlocked);
    }

    function test_depositRevertsZero() public {
        uint256 unlockTime = block.timestamp + ONE_DAY;
        
        vm.prank(user1);
        vm.expectRevert("Deposit must be greater than zero");
        vault.deposit{value: 0}(unlockTime);
    }

    function test_depositRevertsPastTime() public {
        uint256 pastTime = block.timestamp - 1;
        
        vm.prank(user1);
        vm.expectRevert("Unlock time must be in the future");
        vault.deposit{value: DEPOSIT_AMOUNT}(pastTime);
    }

    function test_withdrawLocked() public {
        uint256 unlockTime = block.timestamp + ONE_DAY;
        
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(unlockTime);
        
        vm.prank(user1);
        vm.expectRevert("Funds are still locked");
        vault.withdraw(0);
    }

    function test_withdrawUnlocked() public {
        uint256 unlockTime = block.timestamp + ONE_DAY;
        
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(unlockTime);
        
        vm.warp(unlockTime);
        
        uint256 balanceBefore = user1.balance;
        
        vm.prank(user1);
        vault.withdraw(0);
        
        assertEq(user1.balance, balanceBefore + DEPOSIT_AMOUNT);
        
        (, , bool active, ) = vault.getVault(user1, 0);
        assertFalse(active);
    }

    function test_withdrawInactive() public {
        uint256 unlockTime = block.timestamp + ONE_DAY;
        
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(unlockTime);
        
        vm.warp(unlockTime);
        
        vm.prank(user1);
        vault.withdraw(0);
        
        vm.prank(user1);
        vm.expectRevert("Vault is not active");
        vault.withdraw(0);
    }

    function test_withdrawAll() public {
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY);
        
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY * 2);
        
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY * 10);
        
        vm.warp(block.timestamp + ONE_DAY * 3);
        
        uint256 balanceBefore = user1.balance;
        
        vm.prank(user1);
        vault.withdrawAll();
        
        assertEq(user1.balance, balanceBefore + DEPOSIT_AMOUNT * 2);
        assertEq(vault.getTotalBalance(user1), DEPOSIT_AMOUNT);
    }

    function test_withdrawAllReverts() public {
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY);
        
        vm.prank(user1);
        vm.expectRevert("No unlocked funds available");
        vault.withdrawAll();
    }

    function test_viewFunctions() public {
        vm.prank(user1);
        vault.deposit{value: 1 ether}(block.timestamp + 100);
        
        vm.prank(user1);
        vault.deposit{value: 2 ether}(block.timestamp + 1000);
        
        assertEq(vault.getTotalBalance(user1), 3 ether);
        assertEq(vault.getUnlockedBalance(user1), 0);
        
        vm.warp(block.timestamp + 200);
        
        assertEq(vault.getUnlockedBalance(user1), 1 ether);
    }

    function test_getActiveVaults() public {
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + 100);
        
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + 200);
        
        vm.warp(150);
        
        vm.prank(user1);
        vault.withdraw(0);
        
        (uint[] memory ids, uint[] memory bals, uint[] memory times) = vault.getActiveVaults(user1);
        
        assertEq(ids.length, 1);
        assertEq(ids[0], 1);
    }
}