#!/usr/bin/env bash
set -euo pipefail

source .env

DEPLOYER_ADDR=$(cast wallet address --private-key "$PRIVATE_KEY")
echo "Deploying CrossQuest Omni from: $DEPLOYER_ADDR"

echo "=== 1. Deploying QuestEmitter on Unichain Sepolia (1301) ==="
ORIGIN_CONTRACT=$(forge create src/QuestEmitter.sol:QuestEmitter \
  --rpc-url "$UNICHAIN_SEPOLIA_RPC" \
  --private-key "$PRIVATE_KEY" \
  --broadcast --json | jq -r '.deployedTo')
echo "QuestEmitter: $ORIGIN_CONTRACT"

echo "=== 2. Deploying BadgeReactive on Reactive Lasna Omni (5318007) ==="
REACTIVE_CONTRACT=$(forge create src/BadgeReactive.sol:BadgeReactive \
  --rpc-url "$REACTIVE_OMNI_RPC" \
  --private-key "$PRIVATE_KEY" \
  --value 0.2ether \
  --constructor-args "$ORIGIN_CONTRACT" \
  --broadcast --json | jq -r '.deployedTo')
echo "BadgeReactive: $REACTIVE_CONTRACT"

echo "=== 3. Deploying DynamicBadgeNFT on Base Sepolia (84532) ==="
NFT_CONTRACT=$(forge create src/DynamicBadgeNFT.sol:DynamicBadgeNFT \
  --rpc-url "$BASE_SEPOLIA_RPC" \
  --private-key "$PRIVATE_KEY" \
  --value 0.005ether \
  --constructor-args "$BASE_CALLBACK_PROXY" "$REACTIVE_CONTRACT" "$DEPLOYER_ADDR" \
  --broadcast --json | jq -r '.deployedTo')
echo "DynamicBadgeNFT: $NFT_CONTRACT"

echo "=== 4. Activating Reactive Subscription on Lasna Omni ==="
cast send "$REACTIVE_CONTRACT" "activate(address)" "$NFT_CONTRACT" \
  --rpc-url "$REACTIVE_OMNI_RPC" \
  --private-key "$PRIVATE_KEY"

echo ""
echo "Deployment complete!"
echo "ORIGIN_CONTRACT=$ORIGIN_CONTRACT"
echo "REACTIVE_CONTRACT=$REACTIVE_CONTRACT"
echo "NFT_CONTRACT=$NFT_CONTRACT"
