// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

contract Vault {
    address public owner;
    uint256 public unlockTime;

    mapping(address => uint256) public shares;
    uint256 public totalShares;

    mapping(address => uint256) public lastWithdrawTime;
    mapping(address => uint256) public dailyLimit;

    constructor(uint256 _unlockTime) payable {
        require(
            _unlockTime > block.timestamp,
            "Unlock time must be in the future"
        );
        owner = msg.sender;
        unlockTime = _unlockTime;
    }

    function addBeneficiary(address _beneficiary, uint256 _share) external {
        require(msg.sender == owner, "Not owner"); // only owner can add
        require(_share > 0 && _share <= 100, "Invalid share"); // share 1-100%

        uint256 newTotal = totalShares - shares[_beneficiary] + _share;
        require(newTotal <= 100, "Total shares exceed 100");

        shares[_beneficiary] = _share;
        totalShares = newTotal;
    }

    function setDailyLimit(address _beneficiary, uint256 _limit) external {
        require(msg.sender == owner, "Not owner");
        require(shares[_beneficiary] > 0, "Not a beneficiary");
        dailyLimit[_beneficiary] = _limit;
    }

    // принимаем ETH
    function deposit() external payable {}

    // передает все владельцу, но только после unlockTime
    function withdraw() external {
        require(msg.sender == owner, "Not owner");
        require(block.timestamp >= unlockTime, "Too early");

        uint256 amount = address(this).balance;
        (bool success, ) = owner.call{value: amount}("");
        require(success, "Transfer failed");
    }

    function withdrawPartial(uint256 _amount) external {
        require(shares[msg.sender] > 0, "Not a beneficiary");
        require(block.timestamp >= unlockTime, "Too early");
        require(_amount <= dailyLimit[msg.sender], "Exceeds daily limit");
        require(
            block.timestamp - lastWithdrawTime[msg.sender] >= 1 days,
            "Already withdrawn today"
        );

        uint256 maxAllowed = (address(this).balance * shares[msg.sender]) / 100;
        require(_amount <= maxAllowed, "Amount exceeds your share");

        lastWithdrawTime[msg.sender] = block.timestamp;

        (bool success, ) = msg.sender.call{value: _amount}("");
        require(success, "Transfer failed");
    }

    function extendUnlock(uint256 _newUnlockTime) external {
        require(msg.sender == owner, "Not owner");
        require(_newUnlockTime > unlockTime, "Must be later");
        unlockTime = _newUnlockTime;
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }

    receive() external payable {}
}
