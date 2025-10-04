// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Clones} from "@openzeppelin/contracts/proxy/Clones.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IFactory} from "../interfaces/IFactory.sol";

/**
 * @title Factory
 * @notice Factory contract for creating and managing crowdfunding projects
 * @dev Uses EIP-1167 minimal proxy pattern for gas-efficient project deployment
 */
contract Factory is IFactory, Ownable, ReentrancyGuard {
    // ============ Constants ============

    /// @notice Maximum platform fee in basis points (10%)
    uint256 public constant MAX_PLATFORM_FEE = 1000;

    /// @notice Basis points divisor (100%)
    uint256 public constant BASIS_POINTS = 10000;

    /// @notice Maximum number of tiers allowed per project
    uint256 public constant MAX_TIERS = 10;

    /// @notice Maximum number of milestones allowed per project
    uint256 public constant MAX_MILESTONES = 10;

    // ============ State Variables ============

    /// @notice Implementation contract for projects
    address public projectImplementation;

    /// @notice Implementation contract for NFTs
    address public nftImplementation;

    /// @notice Platform fee in basis points (e.g., 250 = 2.5%)
    uint256 public platformFee;

    /// @notice Address that receives platform fees
    address public feeRecipient;

    /// @notice Whether project creation is paused
    bool public projectCreationPaused;

    /// @notice Counter for project IDs
    uint256 private _projectIdCounter;

    /// @notice Mapping from project ID to project address
    mapping(uint256 => address) private _projects;

    /// @notice Mapping from creator address to their project addresses
    mapping(address => address[]) private _projectsByCreator;

    /// @notice Mapping to check if an address is a valid project
    mapping(address => bool) public isValidProject;

    // ============ Constructor ============

    /**
     * @notice Initializes the factory contract
     * @param _projectImplementation Initial project implementation address
     * @param _nftImplementation Initial NFT implementation address
     * @param _feeRecipient Initial fee recipient address
     * @param _platformFee Initial platform fee in basis points
     */
    constructor(
        address _projectImplementation,
        address _nftImplementation,
        address _feeRecipient,
        uint256 _platformFee
    ) Ownable(msg.sender) {
        if (_projectImplementation == address(0)) revert InvalidAddress();
        if (_nftImplementation == address(0)) revert InvalidAddress();
        if (_feeRecipient == address(0)) revert InvalidAddress();
        if (_platformFee > MAX_PLATFORM_FEE) revert InvalidFeePercentage();

        projectImplementation = _projectImplementation;
        nftImplementation = _nftImplementation;
        feeRecipient = _feeRecipient;
        platformFee = _platformFee;
    }

    // ============ External Functions ============

    /**
     * @inheritdoc IFactory
     */
    function createProject(ProjectParams calldata params)
        external
        payable
        override
        nonReentrant
        returns (uint256 projectId, address projectAddress)
    {
        // Check if project creation is paused
        if (projectCreationPaused) revert ProjectCreationPausedError();

        // Validate parameters
        _validateProjectParams(params);

        // Increment project ID
        projectId = ++_projectIdCounter;

        // Deploy project contract using minimal proxy
        projectAddress = Clones.clone(projectImplementation);

        // Deploy NFT contract using minimal proxy
        address nftContract = Clones.clone(nftImplementation);

        // Store project mapping
        _projects[projectId] = projectAddress;
        _projectsByCreator[params.creator].push(projectAddress);
        isValidProject[projectAddress] = true;

        // TODO: Initialize project contract with params
        // This will be implemented once the Project contract is ready
        // IProject(projectAddress).initialize(params, nftContract);

        // Emit event
        emit ProjectCreated(
            projectId, projectAddress, params.creator, nftContract, params.softCap, params.hardCap
        );

        return (projectId, projectAddress);
    }

    /**
     * @inheritdoc IFactory
     */
    function getProject(uint256 projectId) external view override returns (address) {
        return _projects[projectId];
    }

    /**
     * @inheritdoc IFactory
     */
    function getProjectsByCreator(address creator) external view override returns (address[] memory) {
        return _projectsByCreator[creator];
    }

    /**
     * @inheritdoc IFactory
     */
    function getProjectCount() external view override returns (uint256) {
        return _projectIdCounter;
    }

    /**
     * @inheritdoc IFactory
     */
    function getPlatformFee() external view override returns (uint256) {
        return platformFee;
    }

    /**
     * @inheritdoc IFactory
     */
    function getFeeRecipient() external view override returns (address) {
        return feeRecipient;
    }

    /**
     * @inheritdoc IFactory
     */
    function isProjectCreationPaused() external view override returns (bool) {
        return projectCreationPaused;
    }

    // ============ Admin Functions ============

    /**
     * @inheritdoc IFactory
     */
    function setProjectImplementation(address newImplementation) external override onlyOwner {
        if (newImplementation == address(0)) revert InvalidAddress();
        if (newImplementation == projectImplementation) revert InvalidImplementation();

        address oldImplementation = projectImplementation;
        projectImplementation = newImplementation;

        emit ImplementationUpdated(oldImplementation, newImplementation);
    }

    /**
     * @inheritdoc IFactory
     */
    function setNFTImplementation(address newImplementation) external override onlyOwner {
        if (newImplementation == address(0)) revert InvalidAddress();
        if (newImplementation == nftImplementation) revert InvalidImplementation();

        address oldImplementation = nftImplementation;
        nftImplementation = newImplementation;

        emit NFTImplementationUpdated(oldImplementation, newImplementation);
    }

    /**
     * @inheritdoc IFactory
     */
    function setPlatformFee(uint256 newFee) external override onlyOwner {
        if (newFee > MAX_PLATFORM_FEE) revert InvalidFeePercentage();

        uint256 oldFee = platformFee;
        platformFee = newFee;

        emit PlatformFeeUpdated(oldFee, newFee);
    }

    /**
     * @inheritdoc IFactory
     */
    function setFeeRecipient(address newRecipient) external override onlyOwner {
        if (newRecipient == address(0)) revert InvalidAddress();

        address oldRecipient = feeRecipient;
        feeRecipient = newRecipient;

        emit FeeRecipientUpdated(oldRecipient, newRecipient);
    }

    /**
     * @inheritdoc IFactory
     */
    function setPausedProjectCreation(bool paused) external override onlyOwner {
        projectCreationPaused = paused;
        emit ProjectCreationPaused(paused);
    }

    // ============ Internal Functions ============

    /**
     * @notice Validates project parameters
     * @param params Project parameters to validate
     */
    function _validateProjectParams(ProjectParams calldata params) internal view {
        // Validate creator address
        if (params.creator == address(0)) revert InvalidAddress();

        // Validate funding caps
        if (params.softCap == 0) revert InvalidSoftCap();
        if (params.hardCap <= params.softCap) revert InvalidHardCap();

        // Validate time range
        if (params.startTime < block.timestamp) revert InvalidTimeRange();
        if (params.endTime <= params.startTime) revert InvalidTimeRange();

        // Validate tiers
        if (params.tiers.length == 0 || params.tiers.length > MAX_TIERS) {
            revert InvalidTierConfiguration();
        }
        _validateTiers(params.tiers);

        // Validate milestones
        if (params.milestones.length == 0 || params.milestones.length > MAX_MILESTONES) {
            revert InvalidMilestoneConfiguration();
        }
        _validateMilestones(params.milestones);

        // Validate NFT parameters
        if (bytes(params.nftName).length == 0) revert InvalidTierConfiguration();
        if (bytes(params.nftSymbol).length == 0) revert InvalidTierConfiguration();
        if (params.maxNFTSupply == 0) revert InvalidTierConfiguration();
    }

    /**
     * @notice Validates tier configurations
     * @param tiers Array of tier configurations
     */
    function _validateTiers(TierConfig[] calldata tiers) internal pure {
        uint256 previousMax = 0;

        for (uint256 i = 0; i < tiers.length; i++) {
            // Check that minAmount is greater than previous tier's maxAmount
            if (tiers[i].minAmount <= previousMax) {
                revert InvalidTierConfiguration();
            }

            // Check that maxAmount is greater than minAmount
            if (tiers[i].maxAmount <= tiers[i].minAmount) {
                revert InvalidTierConfiguration();
            }

            // Check that rarity is valid (0-3)
            if (tiers[i].rarity > 3) {
                revert InvalidTierConfiguration();
            }

            // Check that maxSupply is greater than 0
            if (tiers[i].maxSupply == 0) {
                revert InvalidTierConfiguration();
            }

            previousMax = tiers[i].maxAmount;
        }
    }

    /**
     * @notice Validates milestone configurations
     * @param milestones Array of milestone configurations
     */
    function _validateMilestones(MilestoneConfig[] calldata milestones) internal pure {
        uint256 totalPercentage = 0;

        for (uint256 i = 0; i < milestones.length; i++) {
            // Check that percentage is greater than 0
            if (milestones[i].percentage == 0) {
                revert InvalidMilestoneConfiguration();
            }

            // Check that description is not empty
            if (bytes(milestones[i].description).length == 0) {
                revert InvalidMilestoneConfiguration();
            }

            totalPercentage += milestones[i].percentage;
        }

        // Check that total percentage equals 100% (10000 basis points)
        if (totalPercentage != BASIS_POINTS) {
            revert InvalidMilestoneConfiguration();
        }
    }
}
