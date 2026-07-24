// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {IEntryPoint} from "account-abstraction/interfaces/IEntryPoint.sol";
import {PackedUserOperation} from "account-abstraction/interfaces/PackedUserOperation.sol";
import {Script} from "forge-std/Script.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";

contract SendPackedUserOp is Script {

    using MessageHashUtils for bytes32;
    function run() public {}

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
        // Generate the unsigned data - its actually the raw userOpHash when its not even hashed
        // The userOp is for the sender who is the AAA minimalAccount. Signing of the message however
        // in this AA implementation can be done by the owner of the minimalAccount who is the deployer.
        PackedUserOperation memory unsignedUserOp = _generateUnsignedUserOperation(_callData, minimalAccount, nonce);

        // Get userOpHash. i.e., hash the raw data using keccak256 so that its ready for feeding into
        // the messageHashUtils function from openzeppelin library which converts the hash from just a raw hash
        // to hash that conforms to eip-191 so that the resulting hash or now called digest can be signed.
        bytes32 userOpHash = IEntryPoint(networkConfig.entryPoint).getUserOpHash(unsignedUserOp);

        // EIP-191 signed data or digest format userOpHash. i.e, the correctly formatted hash ready for signing
        bytes32 eip191Digest = userOpHash.toEthSignedMessageHash();

        // sign it the eip-191 formatted hash and return the signature
        // To sign, a private key is needed. However since in the `getOrCreateAnvilEthConfig` in HelperConfig a
        // anvil account was derived using deriveRememberKey and the anvils mnemonic, foundry already has the private
        // key associated with that account. So we can pass the account here and foundry Vm will fetch the private key
        // as it is already unlocked.
        // This is a solution I implemented over a workarouond that the course version had by following the
        // Github issue logged bby PatrickAlphaaC here: https://github.com/foundry-rs/foundry/issues/8225
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(networkConfig.account, eip191Digest);

        // Create the final signed packed user op
        PackedUserOperation memory signedUserOp = unsignedUserOp;
        // Since the unsigned one the signature is still empty, append the signature to it by packing it together in the
        // order of r s v
        signedUserOp.signature = abi.encodePacked(r, s, v);

        return signedUserOp;
    }

    // Generate the raw user op hash. Not even hashed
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
