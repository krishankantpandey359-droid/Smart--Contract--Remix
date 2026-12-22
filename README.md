# Smart Contract Remix

## GitHub Actions

[![CI](https://github.com/krishankantpandey359-droid/Smart--Contract--Remix/actions/workflows/solidity-tests.yml/badge.svg?branch=main)](https://github.com/krishankantpandey359-droid/Smart--Contract--Remix/actions/workflows/solidity-tests.yml)


A learning project containing five Solidity contracts: Ether time-locking, equal-value multi-send, on-chain polling, basic storage, and a Hello World example.

## Contracts

| Contract | Purpose | Important behavior |
|---|---|---|
| `CryptoLocking.sol` | Lock Ether and withdraw after a chosen duration | Deposits from the same address accumulate. A later deposit never shortens the existing unlock time. The deposit record is cleared before the withdrawal call. |
| `MultiSend.sol` | Split the transaction's Ether equally across recipient entries | Rejects an empty list, more than 100 entries, zero Ether, non-divisible amounts, zero addresses, and failed transfers. Duplicate addresses are allowed; each occurrence receives one equal share. A failed recipient reverts the complete transaction. |
| `PollingSystem.sol` | Create polls, accept votes, and return a winner after the poll ends | Requires 2–20 options. Each address gets one vote per poll. The first option wins ties. If nobody votes, the first option is returned with zero votes. |
| `SimpleStorage.sol` | Store an unsigned integer and increment or decrement it | Decrementing when the value is zero reverts under Solidity 0.8 checked arithmetic. |
| `contracts/HelloWorld.sol` | Return a basic Hello World string | Read-only example function. |

## Requirements

- Foundry (Forge)
- Solidity compiler compatible with pragma `^0.8.20`

The GitHub Actions workflow installs Foundry and runs the regression tests on pull requests and relevant pushes to `main`.

## Run the tests locally

From the repository root:

```bash
forge test -vv
```

The test suite covers deposit accumulation and lock extension, locked withdrawals, contract-wallet withdrawals, multi-send validation and atomic reverts, poll validation and voting rules, tie/zero-vote behavior, storage underflow behavior, fuzzed input combinations, and a stateful SimpleStorage invariant. GitHub Actions also runs Slither static analysis and fails on high-severity findings.

## Compile and deploy with Remix

1. Open [Remix IDE](https://remix.ethereum.org/).
2. Import or upload the five `.sol` files from this repository.
3. Select the contract you want to compile in the Solidity Compiler.
4. Choose a compiler version compatible with `^0.8.20`, then compile.
5. In Deploy & Run Transactions, choose the appropriate environment. Use Remix VM for local experiments. Use an injected wallet only when you understand the selected network and transaction costs.
6. Deploy the selected contract and interact with its functions.

These instructions describe a manual Remix workflow. They do not claim that the contracts have been deployed to a public network.

## Security and usage notes

- `CryptoLocking` uses a checked low-level call for withdrawals and clears the caller's deposit record before making the external call. Contract-wallet withdrawals are covered by a regression test.
- `MultiSend` makes an external call for each recipient entry and caps each batch at 100 entries to bound loop work and gas use. Duplicate addresses are intentionally allowed: a repeated address receives multiple equal shares, one for each occurrence. A recipient contract executes code during receipt. Only send Ether to recipient addresses you trust. A revert from any recipient reverts the whole transaction.
- `PollingSystem` caps polls at 20 options to bound duplicate checks and winner calculation. It rejects whitespace-only titles/options and exact duplicate option strings. Duplicate comparison is byte-for-byte, so labels differing by whitespace or letter case remain distinct. The contract does not provide poll-owner permissions or vote privacy. Votes are publicly readable on-chain.
- Polls with tied vote counts return the earliest option in the stored option list. A poll with no votes also returns its first option, with a count of zero.
- These contracts are educational examples. The automated tests are regression checks, not a formal security audit. Review the code and obtain an independent audit before using real funds or deploying in production.

## Repository layout

```text
.
├── CryptoLocking.sol
├── MultiSend.sol
├── PollingSystem.sol
├── SimpleStorage.sol
├── contracts/
│   └── HelloWorld.sol
├── foundry.toml
├── test/
│   ├── CryptoLocking.t.sol
│   └── RemainingContracts.t.sol
└── .github/
    └── workflows/
        └── solidity-tests.yml
```

## Test status

For the current workflow status and complete run history, see the [GitHub Actions page](https://github.com/krishankantpandey359-droid/Smart--Contract--Remix/actions). The CI badge near the top of this README links to the project's configured workflow.

## Author

Srishti Pandey

## Internship dataset context

The dataset or project data supplied for this internship assignment was provided to me by the company during my internship. This describes how I received the working data for the assignment. It does not mean that I created the underlying dataset or that the company was its original publisher. Where this README identifies an upstream public dataset, its original source and applicable attribution remain the dataset provenance. Where the original source, licence, or publication rights are not documented, they remain unverified.
