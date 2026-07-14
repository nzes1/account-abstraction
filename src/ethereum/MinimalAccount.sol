// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {SIG_VALIDATION_FAILED, SIG_VALIDATION_SUCCESS} from "account-abstraction/core/Helpers.sol";
import {IAccount} from "account-abstraction/interfaces/IAccount.sol";
import {IEntryPoint} from "account-abstraction/interfaces/IEntryPoint.sol";
import {PackedUserOperation} from "account-abstraction/interfaces/PackedUserOperation.sol";

/// @title MinimalAccount
/// @notice Simple ERC-4337 account implementation that validates owner signatures and executes calls through the entry
/// point or owner.
contract MinimalAccount is IAccount, Ownable {

    /// @notice Entry point contract authorized to interact with this account.
    IEntryPoint private immutable i_entryPoint;

    /// @notice Thrown when a call is made by an address other than the entry point.
    error MinimalAccount__NotFromEntryPoint();
    /// @notice Thrown when a call is made by neither the entry point nor the owner.
    error MinimalAccount__NotFromEntryPointOrOwner();
    /// @notice Thrown when an external call executed by this account reverts.
    error MinimalAccount__CallExecutionFailed(bytes);

    /// @notice Sets the owner to the deployer and stores the configured entry point.
    /// @param entryPoint The entry point contract address.
    constructor(address entryPoint) Ownable(msg.sender) {
        i_entryPoint = IEntryPoint(entryPoint);
    }

    /// @notice Restricts a function to calls made by the entry point.
    modifier requireFromEntryPoint() {
        if (msg.sender != address(i_entryPoint)) revert MinimalAccount__NotFromEntryPointOrOwner();
        _;
    }

    /// @notice Restricts a function to calls made by the entry point or the owner.
    modifier requireFromEntryPointOrOwner() {
        if (msg.sender != address(i_entryPoint) && msg.sender != owner()) {
            revert MinimalAccount__NotFromEntryPointOrOwner();
        }
        _;
    }

    /// @notice Validates a user operation by checking the signature and pre-funding the entry point account.
    /// @param userOp The packed user operation to validate.
    /// @param userOpHash The hash of the user operation.
    /// @param missingAccountFunds The amount of funds required to cover the pre-fund.
    /// @return validationData A status code indicating whether the signature is valid.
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
        _payPrefund(missingAccountFunds);
    }

    /// @notice Executes a call to a target contract with an optional Ether value.
    /// @param dest The target contract or account to call.
    /// @param value The amount of Ether to send along with the call.
    /// @param funcData The ABI-encoded calldata for the call.
    function execute(address dest, uint256 value, bytes calldata funcData) external requireFromEntryPointOrOwner {
        (bool success, bytes memory result) = dest.call{value: value}(funcData);
        if (!success) revert MinimalAccount__CallExecutionFailed(result);
    }

    /// @notice Accepts native tokens so the account can pay gas fees.
    receive() external payable {}

    /// @notice Recovers the signer from the user operation signature and checks it against the owner.
    /// @param userOp The packed user operation containing the signature to verify.
    /// @param userOpHash The hash of the user operation.
    /// @return validationData A status code indicating whether the recovered signer matches the owner.
    function _validateSignature(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash
    )
        internal
        view
        returns (uint256 validationData)
    {
        bytes32 eip191MessageHash = MessageHashUtils.toEthSignedMessageHash(userOpHash);

        address signer = ECDSA.recover(eip191MessageHash, userOp.signature);

        if (signer != owner()) return SIG_VALIDATION_FAILED;
        return SIG_VALIDATION_SUCCESS;
    }

    /// @notice Sends the missing account funds to the entry point to cover gas costs.
    /// @param missingAccountFunds The amount of native tokens to forward.
    function _payPrefund(uint256 missingAccountFunds) internal {
        if (missingAccountFunds != 0) {
            (bool success,) = payable(msg.sender).call{value: missingAccountFunds, gas: type(uint256).max}("");
            (success);
        }
    }

    /*//////////////////////////////////////////////////////////////
                                GETTERS
    //////////////////////////////////////////////////////////////*/
    /// @notice Returns the configured entry point address.
    /// @return The entry point address.
    function getEntryPoint() external view returns (address) {
        return address(i_entryPoint);
    }

}
