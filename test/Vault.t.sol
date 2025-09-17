// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";

contract VaultTest is Test {
    Vault vault;
    address owner;
    address user;
    address user2;

    function setUp() public {
        owner = address(this);
        user = address(0x1);
        user2 = address(0x2);

        vault = new Vault(block.timestamp + 1 days);

        vm.deal(user, 10 ether);
    }

    function testDeposit() public {
        vault.deposit{value: 1 ether}();
        assertEq(vault.getBalance(), 1 ether);
    }

    function testRecieve() public {
        vm.prank(user);
        (bool success, ) = address(vault).call{value: 2 ether}("");
        assertTrue(success);
        assertEq(vault.getBalance(), 2 ether);
    }

    function testWithdrawTooEarly() public {
        vm.expectRevert(bytes("Too early"));
        vault.withdraw();
    }

    function testWithdrawAfterUnlock() public {
        vm.warp(block.timestamp + 2 days);

        vault.deposit{value: 1 ether}();
        uint256 balanceBefore = owner.balance;

        vault.withdraw();
        assertEq(vault.getBalance(), 0);
        assertEq(owner.balance, balanceBefore + 1 ether);
    }

    function testWithdrawNotOwner() public {
        vm.prank(user);
        vm.expectRevert(bytes("Not owner"));
        vault.withdraw();
    }

    function testAddBeneficiarySuccess() public {
        vm.prank(owner);
        vault.addBeneficiary(user2, 30);
        assertEq(vault.shares(user2), 30);
        assertEq(vault.totalShares(), 30);
    }

    function testUpdateBeneficiary() public {
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 30);
        vault.addBeneficiary(user2, 50);
        vm.stopPrank();
        assertEq(vault.shares(user2), 50);
        assertEq(vault.totalShares(), 50);
    }

    function testExceedTotalShares() public {
        vm.prank(owner);
        vault.addBeneficiary(user2, 60);
        vm.prank(owner);
        vm.expectRevert(bytes("Total shares exceed 100"));
        vault.addBeneficiary(user, 50);
    }

    function testInvalidShareZero() public {
        vm.prank(owner);
        vm.expectRevert(bytes("Invalid share"));
        vault.addBeneficiary(user2, 0);
    }

    function testInvalidShareOver100() public {
        vm.prank(owner);
        vm.expectRevert(bytes("Invalid share"));
        vault.addBeneficiary(user2, 150);
    }

    function testNotOwnerCannotAdd() public {
        vm.prank(user);
        vm.expectRevert(bytes("Not owner"));
        vault.addBeneficiary(user2, 10);
    }

    function testWithdrawPartialSuccess() public {
        vm.deal(address(this), 10 ether);
        payable(address(vault)).transfer(5 ether);
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 50);
        vault.setDailyLimit(user2, 1 ether);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 days);
        vm.prank(user2);
        vault.withdrawPartial(0.5 ether);
        assertEq(address(user2).balance, 0.5 ether);
    }

    function testWithdrawPartialExceedsLimit() public {
        vm.deal(address(this), 10 ether);
        payable(address(vault)).transfer(5 ether);
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 50);
        vault.setDailyLimit(user2, 1 ether);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 days);
        vm.prank(user2);
        vm.expectRevert(bytes("Exceeds daily limit"));
        vault.withdrawPartial(2 ether);
    }

    function testWithdrawPartialExceedsShare() public {
        vm.deal(address(this), 10 ether);
        payable(address(vault)).transfer(5 ether);
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 50);
        vault.setDailyLimit(user2, 5 ether);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 days);
        vm.prank(user2);
        vm.expectRevert(bytes("Amount exceeds your share"));
        vault.withdrawPartial(3 ether);
    }

    function testWithdrawPartialTooEarly() public {
        vm.deal(address(this), 10 ether);
        payable(address(vault)).transfer(5 ether);
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 50);
        vault.setDailyLimit(user2, 5 ether);
        vm.stopPrank();
        vm.prank(user2);
        vm.expectRevert(bytes("Too early"));
        vault.withdrawPartial(0.5 ether);
    }

    function testWithdrawPartialDailyLimitOncePerDay() public {
        vm.deal(address(this), 10 ether);
        payable(address(vault)).transfer(5 ether);
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 50);
        vault.setDailyLimit(user2, 5 ether);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 days);

        vm.prank(user2);
        vault.withdrawPartial(0.5 ether);

        vm.prank(user2);
        vm.expectRevert(bytes("Already withdrawn today"));
        vault.withdrawPartial(0.2 ether); // повторно в тот же день

        // через день можно снова
        vm.warp(block.timestamp + 1 days);
        vm.prank(user2);
        vault.withdrawPartial(0.3 ether);
        assertEq(address(user2).balance, 0.8 ether); // 0.5 + 0.3
    }

    function testNonBeneficiaryCannotWithdraw() public {
        vm.deal(address(this), 10 ether);
        payable(address(vault)).transfer(5 ether);
        vm.startPrank(owner);
        vault.addBeneficiary(user2, 50);
        vault.setDailyLimit(user2, 5 ether);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 days);

        vm.prank(address(0x4));
        vm.expectRevert(bytes("Not a beneficiary"));
        vault.withdrawPartial(0.1 ether);
    }

    function testExtendUnlockSuccess() public {
        uint256 oldUnlock = vault.unlockTime();
        uint256 newUnlock = oldUnlock + 1 days;
        vm.prank(owner);
        vault.extendUnlock(newUnlock);
        assertEq(vault.unlockTime(), newUnlock);
    }

    function testExtendUnlockNotOwner() public {
        uint256 oldUnlock = vault.unlockTime();
        vm.prank(user);
        vm.expectRevert(bytes("Not owner"));
        vault.extendUnlock(oldUnlock + 1 days);
    }

    function testExtendUnlockMustBeLater() public {
        uint256 oldUnlock = vault.unlockTime();
        vm.prank(owner);
        vm.expectRevert(bytes("Must be later"));
        vault.extendUnlock(oldUnlock);
    }

    function testWithdrawBlockedAfterExtend() public {
        vm.warp(block.timestamp + 2 days); // waiting for unlocktime
        uint256 newUnlock = block.timestamp + 1 days; // extending for 1 day
        vm.prank(owner);
        vault.extendUnlock(newUnlock);

        vm.expectRevert(bytes("Too early"));
        vault.withdraw();
    }

    receive() external payable {}
}
