//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

// ZkSync Era imports.
import {
    BOOTLOADER_FORMAL_ADDRESS,
    DEPLOYER_SYSTEM_CONTRACT,
    NONCE_HOLDER_SYSTEM_CONTRACT
} from "lib/foundry-era-contracts/src/system-contracts/contracts/Constants.sol";
import {
    ACCOUNT_VALIDATION_SUCCESS_MAGIC,
    IAccount
} from "lib/foundry-era-contracts/src/system-contracts/contracts/interfaces/IAccount.sol";
import {INonceHolder} from "lib/foundry-era-contracts/src/system-contracts/contracts/interfaces/INonceHolder.sol";
import {
    MemoryTransactionHelper,
    Transaction
} from "lib/foundry-era-contracts/src/system-contracts/contracts/libraries/MemoryTransactionHelper.sol";
import {SystemContractsCaller} from "lib/foundry-era-contracts/src/system-contracts/contracts/libraries/SystemContractsCaller.sol";
import {Utils} from "lib/foundry-era-contracts/src/system-contracts/contracts/libraries/Utils.sol";
import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {ECDSA} from "lib/openzeppelin-contracts/contracts/utils/cryptography/ECDSA.sol";

contract ZkMinimalAccount is Ownable, IAccount {

    using MemoryTransactionHelper for Transaction;

    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error ZkMinimalAccount__NotEnoughBalance();
    error ZkMinimalAccount__NotFromBootLoader();
    error ZkMinimalAccount__NotFromBootLoaderOrOwner();
    error ZkMinimalAccount__ExecutionFailed();
    error ZkMinimalAccount__ValidationFailed();
    error ZkMinimalAccount__PayForTransactionFailed();

    constructor() Ownable(msg.sender) {}

    receive() external payable {}

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/
    modifier requireFromBootLoader() {
        if (msg.sender != BOOTLOADER_FORMAL_ADDRESS) revert ZkMinimalAccount__NotFromBootLoader();
        _;
    }

    modifier requireFromBootLoaderOrOwner() {
        if (msg.sender != BOOTLOADER_FORMAL_ADDRESS && msg.sender != owner()) {
            revert ZkMinimalAccount__NotFromBootLoaderOrOwner();
        }
        _;
    }

    /// @notice Called by the bootloader to validate that an account agrees to process the transaction
    /// (and potentially pay for it).
    // // / @param _txHash The hash of the transaction to be used in the explorer
    // /// @param _suggestedSignedHash The hash of the transaction is signed by EOAs
    /// @param _transaction The transaction itself
    /// @return magic The magic value that should be equal to the signature of this function
    /// if the user agrees to proceed with the transaction.
    /// @dev The developer should strive to preserve as many steps as possible both for valid
    /// and invalid transactions as this very method is also used during the gas fee estimation
    /// (without some of the necessary data, e.g. signature).
    function validateTransaction(
        bytes32,
        /*_txHash*/
        bytes32,
        /*_suggestedSignedHash*/
        Transaction memory _transaction
    )
        external
        payable
        requireFromBootLoader
        returns (bytes4 magic)
    {
        return _validateTransaction(_transaction);
    }

    function executeTransaction(
        bytes32,
        /*_txHash*/
        bytes32,
        /*_suggestedSignedHash*/
        Transaction memory _transaction
    )
        external
        payable
        requireFromBootLoaderOrOwner
    {
        _executeTransaction(_transaction);
    }

    // There is no point in providing possible signed hash in the `executeTransactionFromOutside` method,
    // since it typically should not be trusted.
    function executeTransactionFromOutside(Transaction memory _transaction) external payable {
        bytes4 validationResult = _validateTransaction(_transaction);

        // Only execute if validation succeeds
        if (validationResult == ACCOUNT_VALIDATION_SUCCESS_MAGIC) _executeTransaction(_transaction);
        else revert ZkMinimalAccount__ValidationFailed();
    }

    function payForTransaction(
        bytes32,
        /*_txHash*/
        bytes32,
        /*_suggestedSignedHash*/
        Transaction memory _transaction
    )
        external
        payable
    {
        bool success = _transaction.payToTheBootloader();
        if (!success) revert ZkMinimalAccount__PayForTransactionFailed();
    }

    function prepareForPaymaster(
        bytes32 _txHash,
        bytes32 _possibleSignedHash,
        Transaction memory _transaction
    )
        external
        payable {}

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _validateTransaction(Transaction memory _transaction) internal returns (bytes4 magic) {
        // 1. Increase nonce
        // 2. Validate tx by checking its the owner of the account who signed the tx. This is a simple AA where only
        // owner is the one who is validated as a valid tx source. Just for example.
        // Check if this account address has enough money to pay for gas. i.e., the ZkSyncMinimal address.

        // 1 to increment nonce, use the system contract NonceHolder by calling `incrementMinNonceIfEquals`
        SystemContractsCaller.systemCallWithPropagatedRevert(
            uint32(gasleft()),
            address(NONCE_HOLDER_SYSTEM_CONTRACT),
            0,
            abi.encodeCall(INonceHolder.incrementMinNonceIfEquals, (_transaction.nonce))
        );

        // 2 Check for fee to pay using the `MemoryTransactionHelper` plus any value for the tx
        uint256 totalRequiredBalance = _transaction.totalRequiredBalance();
        // Revert if the AA account does not enough balance to pay for gas fee and the value being part of the
        // transaction. In this implementation, paymaster is not considered.
        if (totalRequiredBalance > address(this).balance) revert ZkMinimalAccount__NotEnoughBalance();

        // 3 Check signature is from the AA owner
        // Get the raw unsigned hash of the transaction object. i.e, hash the transaction struct and exclude the
        // signature.
        bytes32 txHash = _transaction.encodeHash();

        // Get the signer
        address signer = ECDSA.recover(txHash, _transaction.signature);
        bool isValidSigner = signer == owner();

        // If the signer is the owner, proceed. Otherwise revert
        if (isValidSigner) magic = ACCOUNT_VALIDATION_SUCCESS_MAGIC;
        else magic = bytes4(0);

        return magic;
    }

    function _executeTransaction(Transaction memory _transaction) internal {
        // Destination address converted from `transaction.to` which is uint256
        address _to = address(uint160(_transaction.to));

        // Value safe casted from uint256 to uint128
        uint128 _value = Utils.safeCastToU128(_transaction.value);

        // Transaction data
        bytes memory _data = _transaction.data;

        // Not exhaustive - only checking for deployments though the conditional branches are endless.
        if (_to == address(DEPLOYER_SYSTEM_CONTRACT)) {
            uint32 gas = Utils.safeCastToU32(gasleft());
            SystemContractsCaller.systemCallWithPropagatedRevert(gas, _to, _value, _data);
        } else {
            bool success;
            assembly {
                success := call(gas(), _to, _value, add(_data, 0x20), mload(_data), 0, 0)
            }
            if (!success) revert ZkMinimalAccount__ExecutionFailed();
        }
    }

}
