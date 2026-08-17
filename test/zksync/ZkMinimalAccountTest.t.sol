// SPDX-License-Identifier:MIT

pragma solidity ^0.8.30;

import {ZkMinimalAccount} from "../../src/zksync/ZkMinimalAccount.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {Test, console} from "forge-std/Test.sol";
import {BOOTLOADER_FORMAL_ADDRESS} from "lib/foundry-era-contracts/src/system-contracts/contracts/Constants.sol";
import {ACCOUNT_VALIDATION_SUCCESS_MAGIC} from "lib/foundry-era-contracts/src/system-contracts/contracts/interfaces/IAccount.sol";
import {
    MemoryTransactionHelper,
    Transaction
} from "lib/foundry-era-contracts/src/system-contracts/contracts/libraries/MemoryTransactionHelper.sol";

contract ZkMinimalAccountTest is Test {

    ERC20Mock usdc;
    uint256 constant AMOUNT = 1e18;
    address randomUser = makeAddr("Random User Address");
    ZkMinimalAccount zkMinimalAccount;
    bytes32 constant EMPTY_BYTES32 = bytes32(0);

    // To have the default Anvil account unlocked for signing transactions and being owner of the zkMinimalAccount;
    string constant ANVIL_MNEMONIC = "test test test test test test test test test test test junk";
    address anvilAddr;

    function setUp() public {
        usdc = new ERC20Mock();
        zkMinimalAccount = new ZkMinimalAccount();

        // Transfer the ownership to the default Anvil user:
        // first get the address from the mnemonic constant
        (anvilAddr,) = deriveRememberKey(ANVIL_MNEMONIC, 0);
        // Then do the transfer;
        zkMinimalAccount.transferOwnership(anvilAddr);

        vm.label(address(usdc), "USDC");
        vm.label(address(zkMinimalAccount), "ZkMinimalAccount");
        vm.label(anvilAddr, "zkMinimal Account Owner");
    }

    // Owner of the AA calling the executeCommands function directly without the native ZkSync route that involves
    // system contracts like the bootloader.
    function test__OwnerCanExecuteCommandsDirectlyOnTheAAContract() public {
        // Arrange
        // Send encoded function call for minting usdc tokens to the AA address
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);

        // Act
        // Construct a full transaction struct with the functionData above as the data parameter.
        Transaction memory transaction =
            _createUnsignedTransaction(zkMinimalAccount.owner(), dest, 113, value, functionData);

        vm.prank(zkMinimalAccount.owner());
        zkMinimalAccount.executeTransaction(EMPTY_BYTES32, EMPTY_BYTES32, transaction);

        // Assert
        assertEq(usdc.balanceOf(address(zkMinimalAccount)), AMOUNT);
    }

    function test__ValidateTransactionWorksAsExpected() public {
        // Arrange
        // Send encoded function call for minting usdc tokens to the AA address
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);

        // Act
        // Construct a full unsigned transaction struct with the functionData above as the data parameter.
        Transaction memory unsignedTransaction =
            _createUnsignedTransaction(zkMinimalAccount.owner(), dest, 113, value, functionData);

        // Sign the transaction
        Transaction memory signedTransaction = _signTransaction(unsignedTransaction);

        // Fund the zkMinimalAccount with ether for gas payment when bootloader calls validate tx
        vm.deal(address(zkMinimalAccount), 2 ether);

        // The journey for native AA in zkSync involves the node (boot loader address) making the calls.
        vm.prank(BOOTLOADER_FORMAL_ADDRESS);
        // Calling validate Transaction should succeed now
        bytes4 returnedMagicValue =
            zkMinimalAccount.validateTransaction(EMPTY_BYTES32, EMPTY_BYTES32, signedTransaction);

        assertEq(returnedMagicValue, ACCOUNT_VALIDATION_SUCCESS_MAGIC);
    }

    /*//////////////////////////////////////////////////////////////
                                HELPERS
    //////////////////////////////////////////////////////////////*/
    function _createUnsignedTransaction(
        address _from,
        address _to,
        uint8 _txType,
        uint256 _value,
        bytes memory _data
    )
        internal
        view
        returns (Transaction memory)
    {
        bytes32[] memory _factoryDeps = new bytes32[](0);
        return Transaction({
            txType: _txType,
            from: uint256(uint160(_from)),
            to: uint256(uint160(_to)),
            gasLimit: 1_677_716,
            gasPerPubdataByteLimit: 1_677_716,
            maxFeePerGas: 1_677_716,
            maxPriorityFeePerGas: 1_677_716,
            paymaster: 0,
            nonce: vm.getNonce(address(zkMinimalAccount)),
            value: _value,
            reserved: [uint256(0), uint256(0), uint56(0), uint256(0)],
            data: _data,
            signature: hex"",
            factoryDeps: _factoryDeps,
            paymasterInput: hex"",
            reservedDynamic: hex""
        });
    }

    function _signTransaction(Transaction memory _transaction) internal returns (Transaction memory) {
        // Hash the Transaction struct to the expected Hash format
        // NOTE that the encodeHash prepends the returned hash result with the EIP-191 standard requirements where the
        // EIP-122 structured data is prefixed with \x19\x01 as per the EIP-191 spec. So we can say the hash below is
        // already EIP-191 compliant and ready for signing without further conversion/formatting using any library like
        // the common OpenZeppelin MessageHashUtils Library.
        bytes32 unsignedTxHash = MemoryTransactionHelper.encodeHash(_transaction);

        // To sign the hash, we need an unlocked account in Anvil. The anvilAddr defined during setup is unlocked due to
        // the use of deriveRememberKey cheatcode
        // NOTE for illustration purposes, this test always signs using the anvil wallet. In a prod flow, the design
        // would be something like pass an account a a paramter to this helper function that will be signing the
        // transaction so that the function can sign for any user or setup.
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(anvilAddr, unsignedTxHash);

        // to append the signature to the transaction struct passed, first copy the transaction to memory;
        Transaction memory signedTransaction = _transaction;
        signedTransaction.signature = abi.encodePacked(r, s, v);

        // Return the signed transaction where the signature is included:
        return signedTransaction;
    }

}
