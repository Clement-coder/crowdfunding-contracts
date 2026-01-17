// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "../src/CrowdfundingPlatform.sol";

contract CrowdfundingTest is Test {
    CrowdfundingPlatform crowdfunding;
    address creator = address(0x1);
    address contributor1 = address(0x2);
    address contributor2 = address(0x3);
    
    function setUp() public {
        crowdfunding = new CrowdfundingPlatform();
        vm.deal(contributor1, 10 ether);
        vm.deal(contributor2, 5 ether);
    }
    
    function testCreateCampaign() public {
        vm.prank(creator);
        crowdfunding.createCampaign("Test Campaign", "A test campaign", 5 ether, 30);
        
        (address campaignCreator, string memory title,, uint256 goal,,,) = crowdfunding.getCampaign(0);
        assertEq(campaignCreator, creator);
        assertEq(title, "Test Campaign");
        assertEq(goal, 5 ether);
    }
    
    function testContribute() public {
        vm.prank(creator);
        crowdfunding.createCampaign("Test Campaign", "A test campaign", 5 ether, 30);
        
        vm.prank(contributor1);
        crowdfunding.contribute{value: 2 ether}(0);
        
        uint256 contribution = crowdfunding.getContribution(0, contributor1);
        assertEq(contribution, 2 ether);
        
        (,,,, uint256 raised,,) = crowdfunding.getCampaign(0);
        assertEq(raised, 2 ether);
    }
    
    function testSuccessfulCampaign() public {
        vm.prank(creator);
        crowdfunding.createCampaign("Test Campaign", "A test campaign", 3 ether, 30);
        
        vm.prank(contributor1);
        crowdfunding.contribute{value: 2 ether}(0);
        
        vm.prank(contributor2);
        crowdfunding.contribute{value: 1 ether}(0);
        
        (,,,,,, CrowdfundingPlatform.CampaignStatus status) = crowdfunding.getCampaign(0);
        assertTrue(uint(status) == uint(CrowdfundingPlatform.CampaignStatus.Successful));
    }
    
    function testWithdrawFunds() public {
        vm.prank(creator);
        crowdfunding.createCampaign("Test Campaign", "A test campaign", 3 ether, 30);
        
        vm.prank(contributor1);
        crowdfunding.contribute{value: 3 ether}(0);
        
        uint256 creatorBalanceBefore = creator.balance;
        
        vm.prank(creator);
        crowdfunding.withdrawFunds(0);
        
        uint256 creatorBalanceAfter = creator.balance;
        assertEq(creatorBalanceAfter - creatorBalanceBefore, 2.94 ether); // 98% after 2% fee
    }
}
