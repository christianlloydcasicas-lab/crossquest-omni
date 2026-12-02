# CrossQuest Omni — Cross-Chain Dynamic Soulbound Quest Pass

**CrossQuest Omni** is an event-driven, cross-chain dynamic NFT pass powered by **Reactive Network (Lasna Omni)**. Players complete on-chain quests on **Unichain Sepolia**, and Reactive Smart Contracts automatically listen for `QuestCompleted` events, compute XP/tier progression inside the Reactive VM (RVM), and dispatch cross-chain callbacks to mint and dynamically upgrade a 100% on-chain SVG Soulbound Badge on **Base Sepolia**—with zero off-chain relayers, indexers, or cron jobs.

---

## Architecture

```text
┌───────────────────────────┐      1. QuestCompleted(player, questId, xp)       ┌────────────────────────────────────┐
│     Unichain Sepolia      │ ────────────────────────────────────────────────▶ │     Reactive Network (Lasna)       │
│     (Chain ID: 1301)      │                                                   │                                    │
│  QuestEmitter.sol        │                                                   │  BadgeReactive.sol                 │
│  completeQuest(uint8)     │                                                   │  • Subscribes to Unichain logs     │
└───────────────────────────┘                                                   │  • Executes react() in RVM         │
                                                                                │  • Emits Callback(84532, ...)      │
                                                                                └─────────────────┬──────────────────┘
                                                                                                  │
                                                                    2. Cross-Chain Callback       │
                                                                       recordQuestProgress(...)   ▼
┌────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                           Base Sepolia (Chain ID: 84532)                                           │
│                                                                                                                    │
│  DynamicBadgeNFT.sol                                                                                               │
│  • First quest completed  ──▶ Mints CrossQuest Omni Pass (Soulbound ERC-721) at Tier 1                             │
│  • Subsequent quests      ──▶ Increments XP, upgrades Tier, and re-renders 100% on-chain SVG metadata live         │
└────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Deployed Contracts (Live Testnets)

| Component | Network | Chain ID | Contract Address |
| :--- | :--- | :--- | :--- |
| **Origin Quest Registry** | Unichain Sepolia | `1301` | `0xA0e137Aa22d85Bc96757f08F835330250269F354` |
| **Reactive Event Handler** | Reactive Lasna Omni | `5318007` | `0xB3c909faEF6ffB9799eB0e3a4D76668b2Bd7C5F3` |
| **Destination Dynamic NFT** | Base Sepolia | `84532` | `0x9325c94B05f17AF1060F5667639aFb9C8e217037` |

---

## Live End-to-End Verification Proof

* **Reactive Lasna Reserve Status (`BadgeReactive`):** `0.1736 lREACT` funded (`0` debt)
* **Verified Cross-Chain Pass (`Token #3` on Base Sepolia):**
  * **Owner:** `0x7B02190080adbF76534ddBeC4E8702ae155D0Ca0`
  * **Quest 1 (`completeQuest(1)` on Unichain Sepolia):** Automatically minted `CrossQuest Omni Pass #3` on Base Sepolia with `50` XP (`Tier 1`).
  * **Quest 2 (`completeQuest(2)` on Unichain Sepolia):** Automatically triggered Reactive callback on Base Sepolia, upgrading `Token #3` to `150` XP, `2` Quests Completed, and **`TIER 2 // CROSS-CHAIN BUILDER`**.

### Inspect Live On-Chain State (Using Foundry `cast`)

```bash
# 1. Verify Token #3 owner & stats (XP, Quests Completed, Last Updated) on Base Sepolia
cast call 0x9325c94B05f17AF1060F5667639aFb9C8e217037 \
  "ownerOf(uint256)(address)" 3 \
  --rpc-url https://base.org

cast call 0x9325c94B05f17AF1060F5667639aFb9C8e217037 \
  "badgeStats(uint256)(uint256,uint256,uint256)" 3 \
  --rpc-url https://base.org

# 2. Decode live Base64 on-chain JSON metadata from Base Sepolia
cast call 0x9325c94B05f17AF1060F5667639aFb9C8e217037 \
  "tokenURI(uint256)(string)" 3 \
  --rpc-url https://base.org | \
  python3 -c 'import sys, base64, json; uri = sys.stdin.read().strip().strip("\""); data = json.loads(base64.b64decode(uri.split(",")[1])); print(json.dumps({k: v for k, v in data.items() if k != "image"}, indent=2))'
```

---

## How to Run a Live Cross-Chain Test

1. **Complete a quest on Unichain Sepolia** (`questId` `1`, `2`, or `3` per wallet):
   ```bash
   cast send 0xA0e137Aa22d85Bc96757f08F835330250269F354 \
     "completeQuest(uint8)" 1 \
     --rpc-url https://unichain.org \
     --private-key "\$PRIVATE_KEY"
   ```
2. **Wait ~15–20 seconds** for Reactive Lasna Omni to detect the `QuestCompleted` event and execute the callback on Base Sepolia.
3. **Check your minted/upgraded badge on Base Sepolia:**
   ```bash
   cast call 0x9325c94B05f17AF1060F5667639aFb9C8e217037 \
     "balanceOf(address)(uint256)" "\$YOUR_ADDRESS" \
     --rpc-url https://base.org
   ```

---

## Key Features
* **Zero Off-Chain Infrastructure:** Fully autonomous cross-chain execution using Reactive Network's `ISystemContract` event subscriptions and RVM callbacks.
* **100% On-Chain SVG & Metadata:** `DynamicBadgeNFT` dynamically renders tier badges, XP progress, and quest counts directly inside `tokenURI` without IPFS or external servers.
* **Soulbound Non-Transferable Pass:** Overrides ERC-721 transfer approvals/transfers so quest reputation stays bound to the player's wallet.

---

## Repository
* **GitHub:** https://github.com/christianlloydcasicas-lab/crossquest-omni
