# 🚰 Testnet Faucet Simulation

A Clarity smart contract that simulates a testnet faucet, allowing users to claim STX tokens with various limitations and controls. Perfect for learning about contract balances, user limits, and access controls! 💧

## 🌟 Features

- 🎯 **One-time Claims**: Users can claim STX tokens once per address
- ⏰ **Cooldown System**: Alternative claiming with time-based restrictions  
- 🎛️ **Custom Amounts**: Claim specific amounts within limits
- 👑 **Owner Controls**: Admin functions for managing the faucet
- 📊 **Claim Tracking**: Complete history and statistics
- 💰 **Balance Management**: Fund and withdraw from the faucet
- 🔒 **Safety Features**: Multiple validation checks and error handling

## 🚀 Quick Start

### Deploy the Contract

```bash
clarinet deploy
```

### Fund the Faucet

Before users can claim tokens, the faucet needs to be funded:

```clarity
(contract-call? .testnet-faucet-simulation fund-faucet u10000000)
```

### Claim Tokens

Users can claim their tokens using one of these methods:

```clarity
;; Standard one-time claim
(contract-call? .testnet-faucet-simulation claim-tokens)

;; Claim with cooldown (allows multiple claims)
(contract-call? .testnet-faucet-simulation claim-tokens-with-cooldown)

;; Claim custom amount
(contract-call? .testnet-faucet-simulation claim-custom-amount u500000)
```

## 📋 Contract Functions

### 🔓 Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `claim-tokens` | 🎁 Claim tokens once per user | None |
| `claim-tokens-with-cooldown` | ⏰ Claim with time restrictions | None |
| `claim-custom-amount` | 🎯 Claim specific amount | `amount: uint` |
| `fund-faucet` | 💰 Add STX to faucet | `amount: uint` |

### 👑 Owner Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `set-faucet-amount` | 🔧 Set default claim amount | `new-amount: uint` |
| `set-max-claims` | 📊 Set maximum total claims | `new-max: uint` |
| `toggle-faucet` | 🔄 Enable/disable faucet | None |
| `set-cooldown-period` | ⏱️ Set cooldown in blocks | `blocks: uint` |
| `emergency-withdraw` | 🚨 Withdraw funds (owner only) | `amount: uint` |

### 👀 Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-faucet-balance` | 💰 Get contract balance | `uint` |
| `has-user-claimed` | ✅ Check if user claimed | `bool` |
| `get-faucet-stats` | 📈 Get all faucet statistics | `object` |
| `can-claim-with-cooldown` | ⏰ Check cooldown status | `bool` |

## 🎮 Usage Examples

### Check Faucet Status

```clarity
(contract-call? .testnet-faucet-simulation get-faucet-stats)
```

### Check if User Has Claimed

```clarity
(contract-call? .testnet-faucet-simulation has-user-claimed 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### View Claim History

```clarity
(contract-call? .testnet-faucet-simulation get-claim-history u0)
```

## ⚠️ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| `u100` | `ERR_OWNER_ONLY` | 🚫 Only contract owner can perform this action |
| `u101` | `ERR_INSUFFICIENT_BALANCE` | 💸 Contract doesn't have enough STX |
| `u102` | `ERR_ALREADY_CLAIMED` | 🔄 User has already claimed tokens |
| `u103` | `ERR_INVALID_AMOUNT` | ❌ Invalid amount specified |
| `u104` | `ERR_FAUCET_EMPTY` | 🚰 Maximum claims reached |
| `u107` | `ERR_COOLDOWN_ACTIVE` | ⏰ Cooldown period still active |

## 🏗️ Default Configuration

- 💧 **Faucet Amount**: 1,000,000 microSTX (1 STX)
- 🎯 **Max Claims**: 1,000 total claims
- ⏰ **Cooldown Period**: 144 blocks (~24 hours)
- 🔝 **Max Claim Amount**: 5,000,000 microSTX (5 STX)

## 🧪 Testing

The contract includes comprehensive validation and error handling. Test different


