# Account Abstraction Wallets

**Summary**
- **Project**: A minimal account-abstraction (AA) reference implementation for both Ethereum (ERC-4337 style) and zkSync Era.
- **Purpose**: Demonstrates compact, audited-friendly account contracts, Foundry scripts and tests showing how owner-signed operations and native zkSync transactions are validated and executed.

**Folder Layout**
- **src/ethereum**: Ethereum AA contract implementation: [src/ethereum/MinimalAccount.sol](src/ethereum/MinimalAccount.sol)
- **src/zksync**: zkSync Era native AA implementation: [src/zksync/ZkMinimalAccount.sol](src/zksync/ZkMinimalAccount.sol)
- **script/**: Foundry scripts for deployments and user-op construction: [script/DeployMinimalAccount.s.sol](script/DeployMinimalAccount.s.sol), [script/SendPackedUserOp.s.sol](script/SendPackedUserOp.s.sol), [script/HelperConfig.s.sol](script/HelperConfig.s.sol)
- **test/ethereum**: Tests targeting the Ethereum EntryPoint flow: [test/ethereum/MinimalAccountTest.t.sol](test/ethereum/MinimalAccountTest.t.sol)
- **test/zksync**: Tests exercising zkSync native AA behavior: [test/zksync/ZkMinimalAccountTest.t.sol](test/zksync/ZkMinimalAccountTest.t.sol)

**What the code does**
- **MinimalAccount (Ethereum)**: Implements a compact ERC-4337 style account that validates owner signatures, pre-funds the EntryPoint when requested, and executes calls either via the `EntryPoint` or directly by the owner. See [src/ethereum/MinimalAccount.sol](src/ethereum/MinimalAccount.sol) for the full implementation and natspec comments.
- **ZkMinimalAccount (zkSync Era)**: Implements a native zkSync account ABI compatible with the Era system contracts. It validates transactions submitted by the Bootloader, increments nonces via the `NonceHolder`, checks balances, verifies owner ECDSA signatures and executes system calls or external calls. See [src/zksync/ZkMinimalAccount.sol](src/zksync/ZkMinimalAccount.sol).
- **Scripts**: `HelperConfig.s.sol` provides network configs and local Anvil setup (deploying a mock EntryPoint when needed). `DeployMinimalAccount.s.sol` deploys the Ethereum `MinimalAccount` using `HelperConfig`. `SendPackedUserOp.s.sol` helps construct and sign packed user operations for tests.
- **Tests**: Tests illustrate both everyday owner-direct calls and alt-mempool / EntryPoint flows on Ethereum, and Bootloader-driven flows on zkSync. Tests also show how to sign user ops and transaction structs in Foundry using `vm.sign` and `deriveRememberKey`.

**Implementation notes**
- **Signature scheme**: Ethereum side signs an EIP-191 formatted hash of a packed user operation. zkSync side signs an encoded Transaction struct using the `MemoryTransactionHelper` hashing utilities.
- **Nonce management**: zkSync uses the `INonceHolder` system contract and `SystemContractsCaller` helper to increment nonces atomically during validation.
- **Fee handling**: Both implementations include prefund/fee checks — the Ethereum `MinimalAccount` forwards missing funds to the EntryPoint; the zkSync implementation computes `totalRequiredBalance()` and reverts if the account lacks sufficient balance.
- **Access control**: Both contracts permit the account owner to call execution functions directly; the protocol-driven entrypoints (EntryPoint or Bootloader) are restricted via modifiers.

**Running tests (Foundry)**
Prerequisites: `foundryup`/`forge` installed and repos in the workspace (this project is tested using Foundry). Run tests from the repository root.

- **Run all tests**

```bash
forge test
```

- **Run Ethereum-only tests (MinimalAccount)**

```bash
forge test --match-path test/ethereum/MinimalAccountTest.t.sol
```

- **Run zkSync tests (ZkMinimalAccount)**

```bash
forge test --match-path test/zksync/ZkMinimalAccountTest.t.sol --zksync
```

Notes:
- The zkSync tests use `--zksync` to enable the Era test harness and system contracts found in `lib/foundry-era-contracts`.
- Local tests use `script/HelperConfig.s.sol` to deploy a mock `EntryPoint` and derive the Anvil private key via `deriveRememberKey`.

**Useful script commands**
- **Deploy a MinimalAccount (broadcast)**

```bash
forge script script/DeployMinimalAccount.s.sol:DeployMinimalAccount --broadcast --rpc-url <RPC_URL>
```

- **Generate and sign a PackedUserOperation (helper)**

The `SendPackedUserOp` script includes helpers to build and sign PackedUserOperation objects used in tests. In tests it is invoked programmatically; for manual flows use the same script patterns and `vm.sign`.

**References**
- Ethereum AA implementation: [src/ethereum/MinimalAccount.sol](src/ethereum/MinimalAccount.sol)
- zkSync Era implementation: [src/zksync/ZkMinimalAccount.sol](src/zksync/ZkMinimalAccount.sol)
- Test harnesses: [test/ethereum/MinimalAccountTest.t.sol](test/ethereum/MinimalAccountTest.t.sol), [test/zksync/ZkMinimalAccountTest.t.sol](test/zksync/ZkMinimalAccountTest.t.sol)
- Scripts: [script/HelperConfig.s.sol](script/HelperConfig.s.sol), [script/DeployMinimalAccount.s.sol](script/DeployMinimalAccount.s.sol), [script/SendPackedUserOp.s.sol](script/SendPackedUserOp.s.sol)

If you'd like, I can also run the tests from this environment and attach the output, or open a short CONTRIBUTING section with reproducible local steps for CI.
