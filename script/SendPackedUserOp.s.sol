// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {IEntryPoint} from "account-abstraction/interfaces/IEntryPoint.sol";
import {PackedUserOperation} from "account-abstraction/interfaces/PackedUserOperation.sol";
import {Script} from "forge-std/Script.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";

/// @title SendPackedUserOp
/// @notice Foundry script for creating and signing packed user operations for minimal account abstraction wallets.
contract SendPackedUserOp is Script {

    using MessageHashUtils for bytes32;

    /// @notice Empty placeholder for Foundry script execution entry point.
    function run() public {}

    /// @notice Generates a fully signed packed user operation ready for entry point submission.
    /// @param _callData The calldata to be executed by the minimal account.
    /// @param networkConfig Network configuration including the entry point address and signing account.
    /// @param minimalAccount The address of the minimal account contract (the user operation sender).
    /// @return A complete signed PackedUserOperation with valid EIP-191 formatted signature.
    function generateSignedPackedUserOperation(
        bytes memory _callData,
        HelperConfig.NetworkConfig memory networkConfig,
        address minimalAccount
    )
        public
        returns (PackedUserOperation memory)
    {
        // The nonce can be fetched using foundry cheatcode
        uint256 nonce = vm.getNonce(minimalAccount) - 1;

        // Generate the unsigned data — it's actually the raw userOpHash when it's not yet hashed.
        // The userOp is for the sender who is the AA minimalAccount. Signing of the message, however,
        // in this AA implementation can be done by the owner of the minimalAccount (the deployer).
        PackedUserOperation memory unsignedUserOp = _generateUnsignedUserOperation(_callData, minimalAccount, nonce);

        // Get userOpHash: hash the raw data using keccak256 so that it's ready for feeding into
        // the MessageHashUtils function from OpenZeppelin which converts the raw hash to an EIP-191
        // formatted digest that can be signed.
        bytes32 userOpHash = IEntryPoint(networkConfig.entryPoint).getUserOpHash(unsignedUserOp);

        // EIP-191 formatted digest of userOpHash — the correctly formatted hash ready for signing.
        bytes32 eip191Digest = userOpHash.toEthSignedMessageHash();

        // Sign the EIP-191 formatted digest and return the signature.
        // To sign, a private key is needed. However, since `getOrCreateAnvilEthConfig` in HelperConfig
        // derives an anvil account from the mnemonic, Foundry already knows the private key for that account
        // (it's unlocked). Passing the account index to vm.sign allows Foundry to sign without exposing keys.
        // This approach follows the workaround discussed here:
        // https://github.com/foundry-rs/foundry/issues/8225
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(networkConfig.account, eip191Digest);

        // Create the final signed packed user op
        PackedUserOperation memory signedUserOp = unsignedUserOp;
        // Since the unsigned one still has an empty signature, append the signature to it by packing r, s, v together
        signedUserOp.signature = abi.encodePacked(r, s, v);

        return signedUserOp;
    }

    /// @notice Generates an unsigned packed user operation with predefined gas and fee parameters.
    /// @param _callData The calldata to be executed.
    /// @param _sender The account that will execute the operation (the user operation sender).
    /// @param _nonce The account nonce for this operation.
    /// @return An unsigned PackedUserOperation with placeholder gas limits and fees.
    function _generateUnsignedUserOperation(
        bytes memory _callData,
        address _sender,
        uint256 _nonce
    )
        internal
        pure
        returns (PackedUserOperation memory)
    {
        uint128 verificationGasLimit = 16_777_216;
        uint128 callGasLimit = verificationGasLimit;
        uint128 maxPriorityFeePerGas = 256;
        uint128 maxFeePerGas = maxPriorityFeePerGas;

        return PackedUserOperation({
            sender: _sender,
            nonce: _nonce,
            initCode: hex"",
            callData: _callData,
            accountGasLimits: bytes32(uint256(verificationGasLimit) << 128 | callGasLimit),
            preVerificationGas: verificationGasLimit,
            gasFees: bytes32(uint256(maxPriorityFeePerGas) << 128 | maxFeePerGas),
            paymasterAndData: hex"",
            signature: hex""
        });
    }

}
