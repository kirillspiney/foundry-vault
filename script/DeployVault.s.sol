// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Script} from "forge-std/Script.sol";
import {Vault} from "../src/Vault.sol";

contract DeployVault is Script {
    function run() external returns (Vault) {
        uint256 unlock = block.timestamp + 1 days;
        vm.startBroadcast();
        Vault vault = new Vault(unlock);
        vm.stopBroadcast();
        return vault;
    }
}