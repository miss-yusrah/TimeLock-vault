// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {vaultV1} from "../src/vaultV1.sol";
import {vaultV2} from "../src/vaultV2.sol";

contract VaultV2Test is Test {
    vaultV1 public vault;
    address public proxy;
    address internal user1;

    uint256 constant ONE_DAY = 1 days;
    uint256 constant DEPOSIT_AMOUNT = 1 ether;

    function setUp() public {
        user1 = makeAddr("user1");
        vm.deal(user1, 100 ether);

        proxy = Upgrades.deployUUPSProxy(
            "vaultV1.sol:vaultV1",
            abi.encodeCall(vaultV1.initialize, (address(this)))
        );
        vault = vaultV1(payable(proxy));
    }

    function test_version() public {
        Upgrades.upgradeProxy(proxy, "vaultV2.sol:vaultV2", "");
        vaultV2 v2 = vaultV2(payable(proxy));
        assertEq(v2.version(), 2);
    }

    function test_addNote() public {
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY);

        Upgrades.upgradeProxy(proxy, "vaultV2.sol:vaultV2", "");
        vaultV2 v2 = vaultV2(payable(proxy));

        vm.prank(user1);
        v2.addNote(0, "Test note");

        assertEq(v2.getNote(user1, 0), "Test note");
    }

    function test_extendVault() public {
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY);

        Upgrades.upgradeProxy(proxy, "vaultV2.sol:vaultV2", "");
        vaultV2 v2 = vaultV2(payable(proxy));

        uint256 oldTime;
        (, oldTime, , ) = vault.getVault(user1, 0);

        vm.prank(user1);
        v2.extendVault(0, block.timestamp + ONE_DAY * 3);

        (, uint256 newTime, , ) = v2.getVault(user1, 0);
        assertGt(newTime, oldTime);
    }

    function test_extendReverts() public {
        vm.prank(user1);
        vault.deposit{value: DEPOSIT_AMOUNT}(block.timestamp + ONE_DAY);

        Upgrades.upgradeProxy(proxy, "vaultV2.sol:vaultV2", "");
        vaultV2 v2 = vaultV2(payable(proxy));

        vm.prank(user1);
        vm.expectRevert("New time must be later");
        v2.extendVault(0, block.timestamp + ONE_DAY / 2);
    }
}