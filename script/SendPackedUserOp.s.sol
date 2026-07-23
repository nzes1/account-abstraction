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
        HelperConfig.NetworkConfig memory networkConfig
    )
        public
        returns (PackedUserOperation memory)
    {
        // The nonce can be fetched using foundry cheatcode
        uint256 nonce = vm.getNonce(networkConfig.account);
        // Generate the unsigned data - its actually the raw userOpHash when its not even hashed
        PackedUserOperation memory unsignedUserOp =
            _generateUnsignedUserOperation(_callData, networkConfig.account, nonce);

        // Get userOpHash. i.e., hash the raw data using keccak256 so that its ready for feeding into
        // the messageHashUtils function from openzeppelin library which converts the hash from just a raw hash
        // to hash that conforms to eip-191 so that the resulting hash or now called digest can be signed.
        bytes32 userOpHash = IEntryPoint(networkConfig.entryPoint).getUserOpHash(unsignedUserOp);

        // EIP-191 signed data or digest format userOpHash. i.e, the correctly formatted hash ready for signing
        bytes32 eip191Digest = userOpHash.toEthSignedMessageHash();

        // sign it the eip-191 formatted hash and return the signature
        // To sign, we need the private key of the account that anvil broadcasted with in the HelperConfig
        // script. We can get the pk from the helper library we created. This is the private key of the
        // `networkConfig.account` user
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
