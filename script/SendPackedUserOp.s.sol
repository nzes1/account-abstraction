// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {PackedUserOperation} from "account-abstraction/interfaces/PackedUserOperation.sol";
import {Script} from "forge-std/Script.sol";

contract SendPackedUserOp is Script {

    function run() public {}

    function generateSignedPackedUserOperation(
        bytes memory _callData,
        address _sender
    )
        public
        returns (PackedUserOperation memory)
    {
        uint256 nonce = vm.getNonce(_sender);
        // Generate the unsigned data
        PackedUserOperation memory unsignedUserOp = _generateUnsignedUserOperation(_callData, _sender, nonce);

        // sign it and return it
    }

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
