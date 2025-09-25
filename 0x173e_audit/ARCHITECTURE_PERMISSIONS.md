# Architecture & Permissions Analysis - StakingRewards Contract

**Contract:** StakingRewards
**Address:** 0x173e314c7635b45322cd8cb14f44b312e079f3af
**Chain:** Ethereum Mainnet (chainId: 1)
**Block:** 21725000 (as of 2025-09-25)

## System Architecture

### Contract Hierarchy
```
StakingRewards (0x173e314c7635b45322cd8cb14f44b312e079f3af)
├── Pausable (abstract)
│   └── Owned
├── ReentrancyGuard (OpenZeppelin)
└── IStakingRewards (interface)
```

### External Dependencies
- **Staking Token:** USDS Stablecoin (0xdc035d45d973e3ec169d2276ddab16f1e407384f)
- **Rewards Token:** Spark (0xc20059e0317de91738d13af027dfc4a50781b066)
- **Owner:** DSPauseProxy (0xbe8e3e3618f7474f8cb1d074a26affef007e98fb) - MakerDAO governance proxy
- **Rewards Distribution:** 0x3959e23a63ca7ac12d658bb44f90cb1f7ee4c02c

## Control Graph

```mermaid
graph TD
    DSPauseProxy[DSPauseProxy<br/>0xbe8e3e3618f7474f8cb1d074a26affef007e98fb] -->|owns| StakingRewards[StakingRewards<br/>0x173e314c7635b45322cd8cb14f44b312e079f3af]
    RewardsDistribution[RewardsDistribution<br/>0x3959e23a63ca7ac12d658bb44f90cb1f7ee4c02c] -->|notifies rewards| StakingRewards
    StakingRewards -->|manages| USDS[USDS Token<br/>0xdc035d45d973e3ec169d2276ddab16f1e407384f]
    StakingRewards -->|distributes| SPK[Spark Token<br/>0xc20059e0317de91738d13af027dfc4a50781b066]
```

## Permission Matrix

### Role: Owner (0xbe8e3e3618f7474f8cb1d074a26affef007e98fb)

| Permission | Functions | Scope | Code Reference |
|------------|-----------|-------|----------------|
| **Pause Control** | `setPaused(bool)` | Can pause/unpause staking operations | [Pausable.sol#L41](https://github.com/makerdao/endgame-toolkit/blob/main/src/synthetix/utils/Pausable.sol#L41) |
| **Ownership Transfer** | `nominateNewOwner(address)` | Can nominate new owner (2-step transfer) | [Owned.sol#L38](https://github.com/makerdao/endgame-toolkit/blob/main/src/synthetix/utils/Owned.sol#L38) |
| **Token Recovery** | `recoverERC20(address,uint256)` | Can recover any ERC20 except staking token | [StakingRewards.sol#L166](https://github.com/makerdao/endgame-toolkit/blob/main/src/synthetix/StakingRewards.sol#L166) |
| **Rewards Duration** | `setRewardsDuration(uint256)` | Can change reward distribution period | [StakingRewards.sol#L172](https://github.com/makerdao/endgame-toolkit/blob/main/src/synthetix/StakingRewards.sol#L172) |
| **Distribution Control** | `setRewardsDistribution(address)` | Can change rewards distribution address | [StakingRewards.sol#L184](https://github.com/makerdao/endgame-toolkit/blob/main/src/synthetix/StakingRewards.sol#L184) |

### Role: RewardsDistribution (0x3959e23a63ca7ac12d658bb44f90cb1f7ee4c02c)

| Permission | Functions | Scope | Code Reference |
|------------|-----------|-------|----------------|
| **Reward Notification** | `notifyRewardAmount(uint256)` | Can set new reward amounts and periods | [StakingRewards.sol#L144](https://github.com/makerdao/endgame-toolkit/blob/main/src/synthetix/StakingRewards.sol#L144) |

## Ownership Resolution

### DSPauseProxy (Owner)
- **Type:** Proxy Contract (DSPause system from MakerDAO)
- **Implementation:** 0x3f8650250df9a3ef830c72720b5bb30b425b92b0
- **Governance Model:** MakerDAO governance with timelock
- **Delay:** Requires checking DSPause delay parameter
- **Controllers:** MakerDAO MKR holders through governance votes

### Evidence

```bash
# Owner verification
cast call 0x173e314c7635b45322cd8cb14f44b312e079f3af "owner()" --rpc-url https://eth.llamarpc.com
# Returns: 0xbe8e3e3618f7474f8cb1d074a26affef007e98fb

# Owner is DSPauseProxy contract
cast code 0xbe8e3e3618f7474f8cb1d074a26affef007e98fb --rpc-url https://eth.llamarpc.com | head -c 4
# Returns: 0x60 (contract bytecode present)

# RewardsDistribution address
cast call 0x173e314c7635b45322cd8cb14f44b312e079f3af "rewardsDistribution()" --rpc-url https://eth.llamarpc.com
# Returns: 0x3959e23a63ca7ac12d658bb44f90cb1f7ee4c02c
```

## Critical Permission Observations

1. **Centralized Control via DSPauseProxy**
   - All critical functions controlled by MakerDAO governance
   - Includes pause capability, token recovery, and reward parameter changes
   - No direct multisig control - routed through governance timelock

2. **Token Recovery Risk**
   - Owner can recover ANY ERC20 except the staking token
   - This includes unclaimed reward tokens
   - Code check at line 167 prevents staking token withdrawal

3. **Reward Distribution Authority**
   - Separate address (0x3959e23a63ca7ac12d658bb44f90cb1f7ee4c02c) controls reward notifications
   - Can be changed by owner at any time
   - No timelock on this specific change

4. **Two-Step Ownership Transfer**
   - Uses nomination pattern requiring acceptance
   - Prevents accidental ownership loss
   - Current nominee: None (address(0))

## Security Implications

1. **Governance Risk**: Contract fully controlled by MakerDAO governance
2. **Pause Risk**: Owner can pause all staking/withdrawal operations indefinitely
3. **Recovery Risk**: Owner can extract reward tokens (not staking tokens)
4. **Duration Change Risk**: Owner can modify reward duration during active periods
5. **Distribution Control**: Owner can redirect reward distribution to any address

## Links to Detailed Analysis
- [StakingRewards Contract Report](./contracts/StakingRewards__1__0x173e314c7635b45322cd8cb14f44b312e079f3af.md)
- [Security Findings Summary](./SUMMARY.md)