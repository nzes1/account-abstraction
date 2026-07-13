// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {SIG_VALIDATION_FAILED, SIG_VALIDATION_SUCCESS} from "account-abstraction/core/Helpers.sol";
import {IAccount} from "account-abstraction/interfaces/IAccount.sol";
import {IEntryPoint} from "account-abstraction/interfaces/IEntryPoint.sol";
import {PackedUserOperation} from "account-abstraction/interfaces/PackedUserOperation.sol";

contract MinimalAccount is IAccount, Ownable {

    IEntryPoint private immutable i_entryPoint;

    error MinimalAccount__NotFromEntryPoint();
    error MinimalAccount__NotFromEntryPointOrOwner();
    error MinimalAccount__CallExecutionFailed(bytes);

    // The owner of the wallet is the deployer. A simple way to validateUserOp is to check the signature was composed
    // by the owner although this means only the owner can send transactions to this wallet or contract
    // Note that the ownership of the wallet can be transferred to a differently owner.
    constructor(address entryPoint) Ownable(msg.sender) {
        i_entryPoint = IEntryPoint(entryPoint);
    }

    modifier requireFromEntryPoint() {
        if (msg.sender != address(i_entryPoint)) revert MinimalAccount__NotFromEntryPointOrOwner();
        _;
    }

    modifier requireFromEntryPointOrOwner() {
        if (msg.sender != address(i_entryPoint) && msg.sender != owner()) {
            revert MinimalAccount__NotFromEntryPointOrOwner();
        }
        _;
    }

    function validateUserOp(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash,
        uint256 missingAccountFunds
    )
        external
        requireFromEntryPoint
        returns (uint256 validationData)
    {
        validationData = _validateSignature(userOp, userOpHash);
        // Send the  gas fee/fee to the entrypoint contract
        _payPrefund(missingAccountFunds);
    }

    // dest is the target contract for relaying tx or calls to, the value is any ether sent along and funcData
    // is the ABI encoded function call and args
    function execute(address dest, uint256 value, bytes calldata funcData) external requireFromEntryPointOrOwner {
        (bool success, bytes memory result) = dest.call{value: value}(funcData);
        if (!success) revert MinimalAccount__CallExecutionFailed(result);
    }

    // Contract needs to accept funds for paying gas to entrypoint.sol since we don't have a paymaster
    receive() external payable {}

    function _validateSignature(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash
    )
        internal
        view
        returns (uint256 validationData)
    {
        // In order to recover the signer of the signature passed in the userOp struct, we need to first convert the
        // userOpHash to a EIP-191 signed data standard format hash using MessageHashUtils.toEthSignedMessageHash. This
        // is also because ECDSA utils expects the hash to be of the EIP-191 format, check natspec for
        // `ECDSA.recover(hash, signature)`
        bytes32 eip191MessageHash = MessageHashUtils.toEthSignedMessageHash(userOpHash);

        // Recover the signer
        address signer = ECDSA.recover(eip191MessageHash, userOp.signature);

        // For simplicity of understanding AA, the signer needs to be the owner of the wallet
        if (signer != owner()) return SIG_VALIDATION_FAILED;
        return SIG_VALIDATION_SUCCESS;
    }

    function _payPrefund(uint256 missingAccountFunds) internal {
        // paying from the wallet or simply the account abstracted account. If a paymaster was there, that would have
        // been specified here.
        if (missingAccountFunds != 0) {
            (bool success,) = payable(msg.sender).call{value: missingAccountFunds, gas: type(uint256).max}("");
            (success);
        }
    }

    /*//////////////////////////////////////////////////////////////
                                GETTERS
    //////////////////////////////////////////////////////////////*/
    function getEntryPoint() external view returns (address) {
        return address(i_entryPoint);
    }

}
