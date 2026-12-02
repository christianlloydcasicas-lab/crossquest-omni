// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { ERC721 } from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import { Strings } from "@openzeppelin/contracts/utils/Strings.sol";
import { Base64 } from "@openzeppelin/contracts/utils/Base64.sol";
import { AbstractCallback } from "@reactive/base/AbstractCallback.sol";
import { IPayable } from "@reactive/interfaces/IPayable.sol";

contract DynamicBadgeNFT is ERC721, AbstractCallback {
    using Strings for uint256;

    struct BadgeStats {
        uint256 xp;
        uint256 questsCompleted;
        uint256 lastUpdated;
    }

    address public immutable secondarySender;
    uint256 private _nextTokenId = 1;
    mapping(address => uint256) public userTokenId;
    mapping(uint256 => BadgeStats) public badgeStats;
    mapping(address => mapping(uint8 => bool)) public processedQuest;

    event BadgeUpgraded(
        address indexed user,
        uint256 indexed tokenId,
        uint8 indexed questId,
        uint256 newXP,
        uint8 newTier
    );

    constructor(address callbackProxy_, address reactiveContract_, address rvmId_)
        payable
        ERC721("CrossQuest Omni Pass", "CQOP")
        AbstractCallback(IPayable(payable(callbackProxy_)), reactiveContract_)
    {
        secondarySender = rvmId_;
    }

    /// @notice Invoked cross-chain via Base Sepolia Callback Proxy
    function awardXP(
        address callbackSender_,
        address user,
        uint8 questId,
        uint256 xpAwarded
    ) external onlyServiceProvider {
        if (callbackSender_ != _CALLBACK_SENDER && callbackSender_ != secondarySender) {
            revert CallbackNotAuthorized(callbackSender_, _CALLBACK_SENDER);
        }
        if (processedQuest[user][questId]) return;
        processedQuest[user][questId] = true;

        uint256 tokenId = userTokenId[user];
        if (tokenId == 0) {
            tokenId = _nextTokenId++;
            userTokenId[user] = tokenId;
            _safeMint(user, tokenId);
        }

        BadgeStats storage stats = badgeStats[tokenId];
        stats.xp += xpAwarded;
        stats.questsCompleted += 1;
        stats.lastUpdated = block.timestamp;

        emit BadgeUpgraded(user, tokenId, questId, stats.xp, getTier(stats.xp));
    }

    function getTier(uint256 xp) public pure returns (uint8) {
        if (xp >= 250) return 3; // Omni Architect
        if (xp >= 100) return 2; // Cross-Chain Builder
        return 1;                // Unichain Initiate
    }

    function getTierLabel(uint8 tier) public pure returns (string memory) {
        if (tier == 3) return "TIER 3 // OMNI ARCHITECT";
        if (tier == 2) return "TIER 2 // CROSS-CHAIN BUILDER";
        return "TIER 1 // UNICHAIN INITIATE";
    }

    function _tierColors(uint8 tier) internal pure returns (string memory, string memory) {
        if (tier == 3) return ("#f59e0b", "#7c2d12"); // Gold / Amber
        if (tier == 2) return ("#38bdf8", "#1e3a8a"); // Electric Cyan / Deep Blue
        return ("#34d399", "#064e3b");                // Emerald / Forest
    }

    function _buildSVG(uint256 tokenId, BadgeStats memory stats, uint8 tier) internal pure returns (string memory) {
        (string memory accent, string memory bg) = _tierColors(tier);
        string memory header = string(
            abi.encodePacked(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400">',
                '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">',
                '<stop offset="0%" stop-color="#090d16"/><stop offset="100%" stop-color="', bg, '"/>',
                '</linearGradient></defs>',
                '<rect width="400" height="400" rx="24" fill="url(#g)" stroke="', accent, '" stroke-width="4"/>',
                '<text x="30" y="55" fill="', accent, '" font-family="monospace" font-size="16" font-weight="bold">CROSSQUEST OMNI PASS</text>',
                '<text x="30" y="80" fill="#94a3b8" font-family="monospace" font-size="12">UNICHAIN -&gt; LASNA -&gt; BASE</text>'
            )
        );

        string memory body = string(
            abi.encodePacked(
                '<circle cx="200" cy="185" r="58" fill="none" stroke="', accent, '" stroke-width="5"/>',
                '<text x="200" y="195" text-anchor="middle" fill="#ffffff" font-family="monospace" font-size="32" font-weight="bold">LV.', uint256(tier).toString(), '</text>',
                '<text x="200" y="280" text-anchor="middle" fill="', accent, '" font-family="monospace" font-size="15" font-weight="bold">', getTierLabel(tier), '</text>',
                '<text x="200" y="315" text-anchor="middle" fill="#e2e8f0" font-family="monospace" font-size="14">XP: ', stats.xp.toString(), ' | QUESTS: ', stats.questsCompleted.toString(), '/3</text>',
                '<text x="200" y="365" text-anchor="middle" fill="#64748b" font-family="monospace" font-size="11">SOULBOUND BADGE #', tokenId.toString(), '</text>',
                '</svg>'
            )
        );

        return string(abi.encodePacked(header, body));
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        BadgeStats memory stats = badgeStats[tokenId];
        uint8 tier = getTier(stats.xp);
        string memory svg = _buildSVG(tokenId, stats, tier);

        string memory json = Base64.encode(
            bytes(
                string(
                    abi.encodePacked(
                        '{"name":"CrossQuest Omni Pass #', tokenId.toString(),
                        '","description":"Dynamic cross-chain soulbound badge powered by Reactive Omni.",',
                        '"attributes":[{"trait_type":"Tier","value":"', getTierLabel(tier),
                        '"},{"trait_type":"XP","value":', stats.xp.toString(),
                        '},{"trait_type":"Quests Completed","value":', stats.questsCompleted.toString(),
                        '}],"image":"data:image/svg+xml;base64,', Base64.encode(bytes(svg)), '"}'
                    )
                )
            )
        );

        return string(abi.encodePacked("data:application/json;base64,", json));
    }

    /// @notice Soulbound enforcement: allow minting only, block transfers
    function _update(address to, uint256 tokenId, address auth) internal override returns (address) {
        address from = _ownerOf(tokenId);
        require(from == address(0), "Soulbound: non-transferable");
        return super._update(to, tokenId, auth);
    }

    function coverDebt() external {
        _coverDebt();
    }
}
