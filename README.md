> [!IMPORTANT]
> This repository is intended for demo and educational purposes only. Do not use the code here in production without a security review.

# Account Abstraction Wallets

<p align="center">
  <img src="./img/ethereum/account-abstraction-again.png" alt="Account Abstraction" width="560" />
</p>

Table of contents
- [What is Account Abstraction?](#what-is-account-abstraction)
- [What this repo demonstrates](#what-this-repo-demonstrates)
- [What this repo does NOT show](#what-this-repo-does-not-show)
- [Getting started](#getting-started)
  - [Requirements](#requirements)
  - [Installation](#installation)
- [Quickstart (commands)](#quickstart-commands)
  - [Vanilla Foundry (Ethereum tests / deploy)](#vanilla-foundry-ethereum)
  - [zkSync Foundry (Era tests / deploy)](#zksync-foundry)
- [Project layout](#project-layout)
- [How the code is implemented (high level)](#how-the-code-is-implemented)
- [Running tests — explicit commands](#running-tests-explicit-commands)
- [Example deployment commands](#example-deployment-commands)
- [Acknowledgements & Credits](#acknowledgements--credits)
- [Disclaimer](#disclaimer)

## What is Account Abstraction?

Account Abstraction (AA) is the idea of treating user accounts as smart contracts. Instead of a single private key controlling an Externally Owned Account (EOA), an account's authorization and execution logic can be implemented in a contract. This enables features such as multisig, social recovery, session keys, paymasters, and off-chain signing / relay flows (alt-mempools).

Useful reading:
- Vitalik's discussion: https://ethereum-magicians.org/t/implementing-account-abstraction-as-part-of-eth1-x/4020
- zkSync AA docs: https://docs.zksync.io/build/developer-reference/account-abstraction.html

## What this repo demonstrates

This repository contains a compact, educational implementation of account-abstraction for both:

- Ethereum / ERC-4337 style flow using an external EntryPoint contract (alt-mempool pattern).
- zkSync Era native account abstraction flow (Bootloader / system contracts).

Highlights:
- A minimal, auditable `MinimalAccount` for Ethereum: owner-signed user operations, validation, and execute paths.
- A `ZkMinimalAccount` for zkSync Era: native transaction validation and execution via the system contracts.
- Foundry scripts and tests that show how to construct, sign and validate packed user operations (using Foundry's `vm.sign`) and how to run the accounts under both flows.

## What this repo does NOT show

- Production-ready wallets or secure key-management pipelines.
- A fully featured relayer/alt-mempool service — the repo shows how to construct userOps but not how to broadcast them to an external mempool service.

## Getting started

### Requirements

- git
- Foundry (forge / cast) — https://getfoundry.sh/
- foundry-zksync (for running zkSync Era tests locally / with the Era toolchain) — https://github.com/matter-labs/foundry-zksync
- Node.js / npm / yarn and Docker (only required for running a local zkSync dev node)

Verify the basics:
```bash
git --version
forge --version
forge-zksync --help   # after installing foundry-zksync (shows zksync commands)
```

### Installation

Clone and initialize submodules (this project uses several libs as submodules):

```bash
git clone https://github.com/nzes1/account-abstraction.git
cd account-abstraction
git submodule sync --recursive
git submodule update --init --recursive
```

Install JavaScript dependencies (for zkSync local node scripts):

```bash
yarn install
```

Run Foundry installers (included helper scripts):

```bash
# standard foundry install (if needed)
foundryup
# if using zkSync toolchain there is a helper script included in the repo
./foundryup-zksync
```

## Quickstart (commands)

Note: run these from the repository root.

### Vanilla Foundry (Ethereum unit tests + deploy helpers)

Run the full test suite for the Ethereum parts:
```bash
forge test --match-path test/ethereum/MinimalAccountTest.t.sol
```

Run all Foundry tests (both Ethereum and zkSync — see zkSync section for extra flags):
```bash
forge test
```

Deploy a MinimalAccount using the included deployment script (example):
```bash
forge script script/DeployMinimalAccount.s.sol:DeployMinimalAccount --rpc-url <RPC_URL> --broadcast
```

### zkSync Foundry (Era tests and deploys)

Build and test with the zksync toolchain (foundry-zksync):

```bash
# ensure foundry-zksync was installed (see Installation section)
forge test --match-path test/zksync/ZkMinimalAccountTest.t.sol --zksync
```

Run all zksync tests using helper target (example):
```bash
# build for zksync
./foundryup-zksync && forge build --zksync
# run zk tests
forge test --match-path test/zksync/ZkMinimalAccountTest.t.sol --zksync
```

Deploy to a local zkSync dev node (local node steps):

1. Start a local zkSync dev node (requires Node.js / yarn and docker in some setups):
```bash
# start a local node; choose in-memory node when prompted
npx zksync-cli dev start
```

2. Deploy to the local node (example uses Make targets provided in the original repo layout):
```bash
# See .env.example and set required env vars. Never put private keys with real funds in plaintext.
make zkdeploy
```

Deploy to zkSync Sepolia/Mainnet (example flow)
- Add `PRIVATE_KEY` and `PRIVATE_KEY_PASSWORD` to `.env` and run the helper to encrypt the key (do not keep plaintext keys):
```bash
make encryptKey
# remove plaintext PRIVATE_KEY and PRIVATE_KEY_PASSWORD from .env after encryption
```
- Run the deploy target with the chosen network configuration in the deploy script.

## Project layout

- [src/ethereum/MinimalAccount.sol](/home/nzesi/Documents/account-abstraction-wallets/src/ethereum/MinimalAccount.sol) — Ethereum ERC-4337 style account implementation
- [src/zksync/ZkMinimalAccount.sol](/home/nzesi/Documents/account-abstraction-wallets/src/zksync/ZkMinimalAccount.sol) — zkSync Era native account implementation
- [script/HelperConfig.s.sol](/home/nzesi/Documents/account-abstraction-wallets/script/HelperConfig.s.sol) — network and testing helpers, Anvil account derivation
- [script/DeployMinimalAccount.s.sol](/home/nzesi/Documents/account-abstraction-wallets/script/DeployMinimalAccount.s.sol) — deploy script for the Ethereum MinimalAccount
- [script/SendPackedUserOp.s.sol](/home/nzesi/Documents/account-abstraction-wallets/script/SendPackedUserOp.s.sol) — helper to build and sign packed userOps in tests
- [test/ethereum/MinimalAccountTest.t.sol](/home/nzesi/Documents/account-abstraction-wallets/test/ethereum/MinimalAccountTest.t.sol) — Ethereum EntryPoint tests
- [test/zksync/ZkMinimalAccountTest.t.sol](/home/nzesi/Documents/account-abstraction-wallets/test/zksync/ZkMinimalAccountTest.t.sol) — zkSync Era tests
- lib/ — submodules: [forge-std], [account-abstraction], [openzeppelin-contracts], [foundry-era-contracts]

## How the code is implemented (high level)

- Ethereum flow (EntryPoint / alt-mempool):
  - Tests construct a `PackedUserOperation` and compute the `userOpHash` using an `EntryPoint` shim.
  - The owner signs an EIP-191 formatted digest of that hash (using Foundry `vm.sign` in tests).
  - `MinimalAccount.validateUserOp` checks signature, funds (prefund pattern), and returns validation info to the EntryPoint.
  - `MinimalAccount.execute` performs the requested call only if called by the EntryPoint or the owner.

- zkSync (Era) flow:
  - Native transactions are validated by the account contract using system helpers (`SystemContractsCaller`, `INonceHolder`, etc.).
  - The `ZkMinimalAccount` uses zkSync hashing helpers to generate the signed digest and checks the Bootloader caller.
  - Nonces are managed through the `NonceHolder` system contract and fee logic is validated using `totalRequiredBalance()`.

## Running tests — explicit commands you can copy/paste

Run only the Ethereum EntryPoint tests:
```bash
forge test --match-path test/ethereum/MinimalAccountTest.t.sol
```

Run only the zkSync Era tests (requires foundry-zksync and the era libs submodule):
```bash
forge test --match-path test/zksync/ZkMinimalAccountTest.t.sol --zksync
```

Run everything (standard Foundry run):
```bash
forge test
```

Common troubleshooting notes
- If tests fail due to missing Era system contracts, be sure to initialize and update submodules:
```bash
git submodule update --init --recursive
```
- Ensure `foundryup` and `foundry-zksync` are installed and available in PATH.

## Example deployment commands

Deploy the Ethereum MinimalAccount (example):
```bash
forge script script/DeployMinimalAccount.s.sol:DeployMinimalAccount --rpc-url <RPC_URL> --broadcast
```

Generate and sign a packed user operation (programmatic helper used in tests):
- The helper lives in [script/SendPackedUserOp.s.sol](/home/nzesi/Documents/account-abstraction-wallets/script/SendPackedUserOp.s.sol)
- In tests the helper is invoked directly; to reproduce locally use Foundry scripts that call the helper and make sure the account used for signing is unlocked in Anvil or provided via `vm.sign`.

## Acknowledgements & Credits
This README and much of the tutorial-style structure is inspired by and adapted from the Cyfrin / PatrickAlphaC minimal-account-abstraction tutorial. See the original project for additional walkthroughs and deploy scripts:
- Original repo: https://github.com/PatrickAlphaC/minimal-account-abstraction

Other references:
- eth-infinitism/account-abstraction: https://github.com/eth-infinitism/account-abstraction
- zkSync docs: https://docs.zksync.io/

## Disclaimer
This repository is for educational purposes only. The contracts and scripts included here have not undergone a formal security review. Do not use private keys backed by real funds in plaintext. Always audit and security-review code before using in production.
