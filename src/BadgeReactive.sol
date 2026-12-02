// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { AbstractReactive } from "@reactive/base/AbstractReactive.sol";
import { ISystemContract } from "@reactive/interfaces/ISystemContract.sol";
import { IReactive } from "@reactive/interfaces/IReactive.sol";

contract BadgeReactive is AbstractReactive {
    uint256 public constant ORIGIN_CHAIN_ID = 1301; // Unichain Sepolia
    uint256 public constant DEST_CHAIN_ID = 84532;  // Base Sepolia
    uint64 public constant CALLBACK_GAS_LIMIT = 500_000;

    uint256 public constant QUEST_COMPLETED_TOPIC_0 =
        uint256(keccak256("QuestCompleted(address,uint8,uint256,uint256)"));

    address public immutable owner;
    address public immutable questEmitter;
    address public destinationNft;
    bool public subscribed;

    event CallbackDispatched(address indexed user, uint8 indexed questId, uint256 xp);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address questEmitter_) payable {
        owner = msg.sender;
        questEmitter = questEmitter_;
    }

    function setDestinationNft(address destinationNft_) external onlyOwner {
        require(destinationNft_ != address(0), "Zero NFT address");
        destinationNft = destinationNft_;
    }

    function activate(address destinationNft_) external onlyOwner {
        require(!subscribed, "Already activated");
        require(destinationNft_ != address(0), "Zero NFT address");

        destinationNft = destinationNft_;
        subscribed = true;

        SYSTEM.subscribe(
            ORIGIN_CHAIN_ID,
            questEmitter,
            QUEST_COMPLETED_TOPIC_0,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE
        );
    }

    function react(IReactive.LogRecord calldata log_) external override onlySystem {
        require(destinationNft != address(0), "Destination NFT not set");

        address user = address(uint160(log_.topic1));
        uint8 questId = uint8(log_.topic2);
        (uint256 xpAwarded, ) = abi.decode(log_.data, (uint256, uint256));

        bytes memory payload = abi.encodeWithSignature(
            "awardXP(address,address,uint8,uint256)",
            address(0),
            user,
            questId,
            xpAwarded
        );

        SYSTEM.requestCallbackV_1_0(
            ISystemContract.CallbackConfiguration_V_1_0({
                chainId: DEST_CHAIN_ID,
                recipient: destinationNft,
                gasLimit: CALLBACK_GAS_LIMIT,
                payload: payload
            })
        );

        emit CallbackDispatched(user, questId, xpAwarded);
    }

    function coverDebt() external {
        _coverDebt();
    }
}
