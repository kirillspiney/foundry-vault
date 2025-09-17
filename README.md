# Vault Smart Contract

This project implements a **Vault** smart contract in Solidity using **Foundry**.  
The Vault allows storing ETH, managing beneficiaries with shares, performing partial withdrawals with limits, and enforcing an unlock time.

---

## Features

1. **Deposit ETH**  
   - Any address can send ETH to the contract using `deposit()` or `receive()`.  

2. **Add Beneficiaries**  
   - The owner can add beneficiaries with a percentage share of the total balance.  
   - The total of all shares cannot exceed 100%.

3. **Partial Withdrawals**  
   - Beneficiaries can withdraw ETH **according to their share**, respecting **dailyLimit** and **unlockTime**.  
   - Daily limit and last withdrawal time are tracked individually.

4. **Limits and Security**  
   - Daily limits can be set for each beneficiary using `setDailyLimit()`.  
   - Protection against withdrawals before unlockTime and exceeding a beneficiary’s share.

---

## Project Structure
```bash
Vault/
├─ sсript/
│  └─ DeployVault.s.sol             # deploy script  
├─ src/
│  └─ Vault.sol                     # main contract  
├─ test/
│  ├─ Vault.t.sol                   # tests
├─ foundry.toml                     # Foundry configuration  
└─ README.md                        # project documentation  
```

---

## Installation and Running Tests

1. Install Foundry:  

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

2. Clone the repository:
```bash
git clone https://github.com/kirillspiney/foundry-vault.git
cd Vault
```

3. Install dependencies (if any):
```bash
forge install
```

4. Run tests:
```bash
forge test
```

License
MIT