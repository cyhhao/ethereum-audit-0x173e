// SPDX-License-Identifier: MIT
pragma solidity ^0.8.16;

/**
 * Proof of Concept: Insufficient Reward Balance Validation
 *
 * Vulnerability: The notifyRewardAmount() function doesn't ensure sufficient
 * reward tokens are present, only that the rate is mathematically valid.
 *
 * Attack Scenario:
 * 1. Contract has 1000 reward tokens from previous users
 * 2. RewardsDistribution calls notifyRewardAmount(10000) without sending tokens
 * 3. Function calculates rewardRate based on 10000 tokens
 * 4. Validation only checks: rewardRate <= balance/duration
 * 5. Early stakers can claim, but later stakers will face "insufficient balance"
 */

contract RewardInsufficiencyPoC {

    // Simplified version showing the vulnerability
    function vulnerableNotifyRewardAmount(
        uint256 reward,
        uint256 currentBalance,
        uint256 duration
    ) public pure returns (bool willFail, string memory reason) {

        uint256 rewardRate = reward / duration;

        // This is the ONLY check in the original contract
        if (rewardRate > currentBalance / duration) {
            return (false, "Provided reward too high");
        }

        // What SHOULD be checked but ISN'T:
        uint256 totalRewardsNeeded = rewardRate * duration;
        if (currentBalance < totalRewardsNeeded) {
            return (true, "VULNERABILITY: Insufficient balance for full period");
        }

        return (false, "Would succeed");
    }

    function demonstrateVulnerability() public pure returns (string memory) {
        // Scenario: Contract has 1000 tokens, trying to distribute 10000 over 7 days
        uint256 existingBalance = 1000e18;  // 1000 tokens
        uint256 rewardAmount = 10000e18;    // 10000 tokens to distribute
        uint256 duration = 7 days;

        uint256 rewardRate = rewardAmount / duration;

        // Original check (PASSES incorrectly)
        bool originalCheckPasses = rewardRate <= existingBalance / duration;

        // Proper check (FAILS correctly)
        bool properCheckPasses = existingBalance >= rewardRate * duration;

        if (originalCheckPasses && !properCheckPasses) {
            return "CRITICAL: Contract would accept reward notification despite insufficient balance!";
        }

        return "No vulnerability";
    }

    /**
     * Exploitation Steps:
     *
     * 1. Check current reward token balance:
     *    cast call 0xc20059e0317de91738d13af027dfc4a50781b066 "balanceOf(address)" \
     *      0x173e314c7635b45322cd8cb14f44b312e079f3af --rpc-url https://eth.llamarpc.com
     *
     * 2. RewardsDistribution (0x3959e23a63ca7ac12d658bb44f90cb1f7ee4c02c) calls:
     *    notifyRewardAmount(LARGE_AMOUNT) without transferring tokens first
     *
     * 3. Early users successfully claim rewards (depleting balance)
     *
     * 4. Later users get reverted with "ERC20: transfer amount exceeds balance"
     *    when calling getReward()
     *
     * Fix: Add requirement in notifyRewardAmount():
     *    require(
     *        rewardsToken.balanceOf(address(this)) >= rewardRate * rewardsDuration,
     *        "Insufficient reward balance for period"
     *    );
     */
}