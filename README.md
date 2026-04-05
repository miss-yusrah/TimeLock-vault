# TimeLock Vault

An upgradable smart contract that allows users to create time-locked vaults for ETH deposits. Funds are locked until a specified unlock time and can be withdrawn by the depositor.

## Overview

- **vaultV1**: Base version with deposit, withdraw, and view functions
- **vaultV2**: Upgrade with note-taking and vault extension features

## Features

- Create time-locked vaults with customizable unlock times
- Withdraw from individual vaults or all unlocked vaults at once
- View active vaults, total balance, and unlocked balance
- Add notes to vaults (v2)
- Extend vault unlock time (v2)

## Usage

```shell
forge build
forge test
```

## Contracts

| Contract | Description |
|----------|-------------|
| vaultV1 | Time-locked vault with deposit/withdraw |
| vaultV2 | Extension with notes and vault extension |