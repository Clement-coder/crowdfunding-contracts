// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import "../src/CrowdfundingPlatform.sol";

contract DeployCrowdfunding is Script {
    function run() external {
        vm.startBroadcast();
        
        CrowdfundingPlatform crowdfunding = new CrowdfundingPlatform();
        
        vm.stopBroadcast();
        
        console.log("CrowdfundingPlatform deployed at:", address(crowdfunding));
    }
}
