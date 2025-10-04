// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title IFactory
 * @notice Interface for the  factory contract
 * @dev Manages project creation and platform configuration
 */
interface IFactory {
    // ============ Structs ============

    /**
     * @notice Configuration for tier-based rewards
     * @param minAmount Minimum contribution amount for this tier
     * @param maxAmount Maximum contribution amount for this tier
     * @param rarity NFT rarity level (0: Common, 1: Rare, 2: Epic, 3: Legendary)
     * @param maxSupply Maximum number of NFTs available in this tier
     */
    struct TierConfig {
        uint256 minAmount;
        uint256 maxAmount;
        uint8 rarity;
        uint256 maxSupply;
    }

    /**
     * @notice Milestone configuration for fund release
     * @param percentage Percentage of total funds to release (in basis points)
     * @param description Milestone description
     * @param unlockTime Earliest time this milestone can be unlocked
     */
    struct MilestoneConfig {
        uint256 percentage; // in basis points (e.g., 3000 = 30%)
        string description;
        uint256 unlockTime; // relative to project end (in seconds)
    }

    /**
     * @notice Parameters for creating a new project
     * @param creator Project creator address
     * @param softCap Minimum funding goal
     * @param hardCap Maximum funding cap
     * @param startTime Project start timestamp
     * @param endTime Project end timestamp
     * @param nftName NFT collection name
     * @param nftSymbol NFT collection symbol
     * @param baseURI Base URI for NFT metadata
     * @param maxNFTSupply Maximum total NFT supply
     * @param tiers Array of tier configurations
     * @param milestones Array of milestone configurations
     */
    struct ProjectParams {
        address creator;
        uint256 softCap;
        uint256 hardCap;
        uint256 startTime;
        uint256 endTime;
        string nftName;
        string nftSymbol;
        string baseURI;
        uint256 maxNFTSupply;
        TierConfig[] tiers;
        MilestoneConfig[] milestones;
    }

    // ============ Events ============

    /**
     * @notice Emitted when a new project is created
     * @param projectId Unique project identifier
     * @param projectAddress Address of the deployed project contract
     * @param creator Address of project creator
     * @param nftContract Address of the NFT contract
     * @param softCap Minimum funding goal
     * @param hardCap Maximum funding cap
     */
    event ProjectCreated(
        uint256 indexed projectId,
        address indexed projectAddress,
        address indexed creator,
        address nftContract,
        uint256 softCap,
        uint256 hardCap
    );

    /**
     * @notice Emitted when project implementation is updated
     * @param oldImplementation Previous implementation address
     * @param newImplementation New implementation address
     */
    event ImplementationUpdated(address indexed oldImplementation, address indexed newImplementation);

    /**
     * @notice Emitted when NFT implementation is updated
     * @param oldImplementation Previous NFT implementation address
     * @param newImplementation New NFT implementation address
     */
    event NFTImplementationUpdated(address indexed oldImplementation, address indexed newImplementation);

    /**
     * @notice Emitted when platform fee is updated
     * @param oldFee Previous fee in basis points
     * @param newFee New fee in basis points
     */
    event PlatformFeeUpdated(uint256 oldFee, uint256 newFee);

    /**
     * @notice Emitted when platform fee recipient is updated
     * @param oldRecipient Previous recipient address
     * @param newRecipient New recipient address
     */
    event FeeRecipientUpdated(address indexed oldRecipient, address indexed newRecipient);

    /**
     * @notice Emitted when project creation is paused or unpaused
     * @param paused True if paused, false if unpaused
     */
    event ProjectCreationPaused(bool paused);

    // ============ Errors ============

    error InvalidSoftCap();
    error InvalidHardCap();
    error InvalidTimeRange();
    error InvalidTierConfiguration();
    error InvalidMilestoneConfiguration();
    error InvalidFeePercentage();
    error InvalidAddress();
    error ProjectCreationPausedError();
    error InvalidImplementation();
    error Unauthorized();

    // ============ Functions ============

    /**
     * @notice Creates a new crowdfunding project
     * @param params Project parameters
     * @return projectId Unique identifier for the created project
     * @return projectAddress Address of the deployed project contract
     */
    function createProject(ProjectParams calldata params)
        external
        payable
        returns (uint256 projectId, address projectAddress);

    /**
     * @notice Gets the address of a project by ID
     * @param projectId Project identifier
     * @return Project contract address
     */
    function getProject(uint256 projectId) external view returns (address);

    /**
     * @notice Gets all projects created by a specific creator
     * @param creator Creator address
     * @return Array of project addresses
     */
    function getProjectsByCreator(address creator) external view returns (address[] memory);

    /**
     * @notice Gets the total number of projects created
     * @return Total project count
     */
    function getProjectCount() external view returns (uint256);

    /**
     * @notice Gets the current platform fee in basis points
     * @return Platform fee (e.g., 250 = 2.5%)
     */
    function getPlatformFee() external view returns (uint256);

    /**
     * @notice Gets the platform fee recipient address
     * @return Fee recipient address
     */
    function getFeeRecipient() external view returns (address);

    /**
     * @notice Checks if project creation is currently paused
     * @return True if paused, false otherwise
     */
    function isProjectCreationPaused() external view returns (bool);

    /**
     * @notice Updates the project implementation contract
     * @param newImplementation New implementation address
     */
    function setProjectImplementation(address newImplementation) external;

    /**
     * @notice Updates the NFT implementation contract
     * @param newImplementation New NFT implementation address
     */
    function setNFTImplementation(address newImplementation) external;

    /**
     * @notice Updates the platform fee
     * @param newFee New fee in basis points (max 1000 = 10%)
     */
    function setPlatformFee(uint256 newFee) external;

    /**
     * @notice Updates the platform fee recipient
     * @param newRecipient New recipient address
     */
    function setFeeRecipient(address newRecipient) external;

    /**
     * @notice Pauses or unpauses project creation
     * @param paused True to pause, false to unpause
     */
    function setPausedProjectCreation(bool paused) external;
}
