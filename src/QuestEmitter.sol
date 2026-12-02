// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

contract QuestEmitter {
    event QuestCompleted(
        address indexed user,
        uint8 indexed questId,
        uint256 xpAwarded,
        uint256 timestamp
    );

    mapping(uint8 => uint256) public questXP;
    mapping(address => mapping(uint8 => bool)) public completed;

    constructor() {
        questXP[1] = 50;  // Quest 1: Unichain Explorer (+50 XP)
        questXP[2] = 100; // Quest 2: Cross-Chain Pioneer (+100 XP)
        questXP[3] = 150; // Quest 3: Omni Speedrunner (+150 XP)
    }

    function completeQuest(uint8 questId) external {
        uint256 xp = questXP[questId];
        require(xp > 0, "Invalid quest");
        require(!completed[msg.sender][questId], "Quest already completed");

        completed[msg.sender][questId] = true;
        emit QuestCompleted(msg.sender, questId, xp, block.timestamp);
    }
}
