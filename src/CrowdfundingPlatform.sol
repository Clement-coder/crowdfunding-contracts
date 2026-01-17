// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract CrowdfundingPlatform {
    enum CampaignStatus { Active, Successful, Failed, Withdrawn }
    
    struct Campaign {
        address creator;
        string title;
        string description;
        uint256 goal;
        uint256 raised;
        uint256 deadline;
        CampaignStatus status;
        bool exists;
    }
    
    mapping(uint256 => Campaign) public campaigns;
    mapping(uint256 => mapping(address => uint256)) public contributions;
    mapping(uint256 => address[]) public contributors;
    
    uint256 public campaignCount;
    uint256 public platformFee = 2; // 2% platform fee
    address public owner;
    
    event CampaignCreated(uint256 indexed campaignId, address indexed creator, string title, uint256 goal, uint256 deadline);
    event ContributionMade(uint256 indexed campaignId, address indexed contributor, uint256 amount);
    event CampaignSuccessful(uint256 indexed campaignId, uint256 totalRaised);
    event FundsWithdrawn(uint256 indexed campaignId, address indexed creator, uint256 amount);
    event RefundIssued(uint256 indexed campaignId, address indexed contributor, uint256 amount);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }
    
    modifier campaignExists(uint256 _campaignId) {
        require(campaigns[_campaignId].exists, "Campaign does not exist");
        _;
    }
    
    modifier onlyCreator(uint256 _campaignId) {
        require(campaigns[_campaignId].creator == msg.sender, "Only campaign creator");
        _;
    }
    
    constructor() {
        owner = msg.sender;
    }
    
    function createCampaign(
        string memory _title,
        string memory _description,
        uint256 _goal,
        uint256 _durationDays
    ) external {
        require(_goal > 0, "Goal must be greater than 0");
        require(_durationDays > 0, "Duration must be greater than 0");
        
        uint256 deadline = block.timestamp + (_durationDays * 1 days);
        
        campaigns[campaignCount] = Campaign(
            msg.sender,
            _title,
            _description,
            _goal,
            0,
            deadline,
            CampaignStatus.Active,
            true
        );
        
        emit CampaignCreated(campaignCount, msg.sender, _title, _goal, deadline);
        campaignCount++;
    }
    
    function contribute(uint256 _campaignId) external payable campaignExists(_campaignId) {
        Campaign storage campaign = campaigns[_campaignId];
        require(campaign.status == CampaignStatus.Active, "Campaign not active");
        require(block.timestamp < campaign.deadline, "Campaign deadline passed");
        require(msg.value > 0, "Must contribute something");
        
        // First-time contributor
        if (contributions[_campaignId][msg.sender] == 0) {
            contributors[_campaignId].push(msg.sender);
        }
        
        contributions[_campaignId][msg.sender] += msg.value;
        campaign.raised += msg.value;
        
        // Check if goal reached
        if (campaign.raised >= campaign.goal) {
            campaign.status = CampaignStatus.Successful;
            emit CampaignSuccessful(_campaignId, campaign.raised);
        }
        
        emit ContributionMade(_campaignId, msg.sender, msg.value);
    }
    
    function withdrawFunds(uint256 _campaignId) external campaignExists(_campaignId) onlyCreator(_campaignId) {
        Campaign storage campaign = campaigns[_campaignId];
        require(
            campaign.status == CampaignStatus.Successful || 
            (block.timestamp >= campaign.deadline && campaign.raised >= campaign.goal),
            "Cannot withdraw funds"
        );
        require(campaign.status != CampaignStatus.Withdrawn, "Already withdrawn");
        
        campaign.status = CampaignStatus.Withdrawn;
        
        uint256 fee = (campaign.raised * platformFee) / 100;
        uint256 creatorAmount = campaign.raised - fee;
        
        payable(campaign.creator).transfer(creatorAmount);
        payable(owner).transfer(fee);
        
        emit FundsWithdrawn(_campaignId, campaign.creator, creatorAmount);
    }
    
    function claimRefund(uint256 _campaignId) external campaignExists(_campaignId) {
        Campaign storage campaign = campaigns[_campaignId];
        require(block.timestamp >= campaign.deadline, "Campaign still active");
        require(campaign.raised < campaign.goal, "Campaign was successful");
        require(campaign.status != CampaignStatus.Withdrawn, "Funds already withdrawn");
        require(contributions[_campaignId][msg.sender] > 0, "No contribution found");
        
        uint256 refundAmount = contributions[_campaignId][msg.sender];
        contributions[_campaignId][msg.sender] = 0;
        
        if (campaign.status != CampaignStatus.Failed) {
            campaign.status = CampaignStatus.Failed;
        }
        
        payable(msg.sender).transfer(refundAmount);
        emit RefundIssued(_campaignId, msg.sender, refundAmount);
    }
    
    function getCampaign(uint256 _campaignId) external view campaignExists(_campaignId) returns (
        address creator,
        string memory title,
        string memory description,
        uint256 goal,
        uint256 raised,
        uint256 deadline,
        CampaignStatus status
    ) {
        Campaign memory campaign = campaigns[_campaignId];
        return (
            campaign.creator,
            campaign.title,
            campaign.description,
            campaign.goal,
            campaign.raised,
            campaign.deadline,
            campaign.status
        );
    }
    
    function getContributors(uint256 _campaignId) external view campaignExists(_campaignId) returns (address[] memory) {
        return contributors[_campaignId];
    }
    
    function getContribution(uint256 _campaignId, address _contributor) external view returns (uint256) {
        return contributions[_campaignId][_contributor];
    }
    
    function setCampaignStatus(uint256 _campaignId, CampaignStatus _status) external campaignExists(_campaignId) {
        Campaign storage campaign = campaigns[_campaignId];
        require(
            msg.sender == campaign.creator || msg.sender == owner,
            "Only creator or owner"
        );
        campaign.status = _status;
    }
    
    function setPlatformFee(uint256 _fee) external onlyOwner {
        require(_fee <= 10, "Fee too high");
        platformFee = _fee;
    }
    
    function emergencyWithdraw() external onlyOwner {
        payable(owner).transfer(address(this).balance);
    }
}
