// SPDX-License-Identifier; MIT

pragma solidity ^0.8.30;
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {IEntryPoint} from "account-abstraction/interfaces/IEntryPoint.sol";
import {Test, console} from "forge-std/Test.sol";
import {DeployMinimalAccount} from "script/DeployMinimalAccount.s.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {PackedUserOperation, SendPackedUserOp} from "script/SendPackedUserOp.s.sol";
import {MinimalAccount} from "src/ethereum/MinimalAccount.sol";

contract MinimalAccountTest is Test {

    HelperConfig helperConfig;
    MinimalAccount minimalAccount;
    ERC20Mock usdc;
    uint256 constant AMOUNT = 1e18;
    address randomUser = makeAddr("Random User Address");
    SendPackedUserOp sendPackedUserOp;

    function setUp() public {
        DeployMinimalAccount deployer = new DeployMinimalAccount();
        (helperConfig, minimalAccount) = deployer.deployMinimalAccount();
        usdc = new ERC20Mock();
        sendPackedUserOp = new SendPackedUserOp();
        vm.label(address(usdc), "USDC");
        vm.label(address(minimalAccount), "Minimal Account");
    }

    // test for USDC mint where;
    // msg.sender for the mint should be the minimalAccount address to mint some amount on the USDC contract.
    // The tx above should be coming from the Entrypoint address to simulate the alt mempools bundling our tx from
    // EntryPoint
    // Since owner can either send txs to the alt mempools or call directly the MinimalAccount contract, the following
    // tests demonstrate both scenarios

    // Without sending to the alt mempools. ie. directly calling the MinimalAccount abstracted account
    function test__OwnerCanExecuteCommandsWithoutUsingTheBundlerRoute() public {
        // Arrange
        // At the start, minimalAccount has zero  usdc tokens
        assertEq(usdc.balanceOf(address(minimalAccount)), 0);

        // Prepare what is to be executed
        address dest = address(usdc);
        uint256 value = 0; // No ether to send along
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(minimalAccount), AMOUNT);

        // Act
        vm.prank(minimalAccount.owner());
        minimalAccount.execute(dest, value, functionData);

        // Assert
        // the minimalAccount usdc balance should increase.
        assertEq(usdc.balanceOf(address(minimalAccount)), AMOUNT);
    }

    function test_NonOwnerCannotExecuteCommandsOnTheMinimalAccount() public {
        // Arrange
        // At the start, minimalAccount has zero  usdc tokens
        assertEq(usdc.balanceOf(address(minimalAccount)), 0);

        // Prepare what is to be executed
        address dest = address(usdc);
        uint256 value = 0; // No ether to send along
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(minimalAccount), AMOUNT);

        // Act
        // A random user attempts to mint usdc to the minimalAccount address which should fail
        vm.prank(randomUser);
        vm.expectPartialRevert(
            MinimalAccount.MinimalAccount__NotFromEntryPointOrOwner.selector, address(minimalAccount)
        );
        minimalAccount.execute(dest, value, functionData);

        // Assert
        // the minimalAccount usdc balance should not increase.
        assertEq(usdc.balanceOf(address(minimalAccount)), 0);
    }

    function test__CorrectSignerCanSuccessfullyBeRecoveredFromSignedUserOp() public {
        // Arrange
        // At the start, minimalAccount has zero  usdc tokens
        assertEq(usdc.balanceOf(address(minimalAccount)), 0);

        // Prepare what is to be executed
        address dest = address(usdc);
        uint256 value = 0; // No ether to send along
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(minimalAccount), AMOUNT);

        // Encode the calldata that EntryPoint call the execute function on our Minimal Account with
        bytes memory executeCallData =
            abi.encodeWithSelector(MinimalAccount.execute.selector, dest, value, functionData);

        // Generate the actual payload that is send to the  entrypoint contract. i.e, the PackedUserOperation send to
        // the alt-mempool
        PackedUserOperation memory packedSignedUserOp = sendPackedUserOp.generateSignedPackedUserOperation(
            executeCallData, helperConfig.getConfig(), address(minimalAccount)
        );

        // Extract the hash from the signed and packed userOpHash
        bytes32 userOpHashWithoutSig =
            IEntryPoint(helperConfig.getConfig().entryPoint).getUserOpHash(packedSignedUserOp);

        // Act by recovering the signer
        // To recover using ECDSA library, the hash above `userOpHashWithoutSig` needs to further be converted to the
        // EIP-191 standard before send to the recover function of ECDSA.
        // Note that the ECDSA recover function used expects the full signature as a bytes object
        address signer =
            ECDSA.recover(MessageHashUtils.toEthSignedMessageHash(userOpHashWithoutSig), packedSignedUserOp.signature);

        // Assert
        // The signer is the first anvil account if no testnet deployment is done. i.e., the owner of minimalAccount as
        // set in the SendPackedUserOp script. The packedSignedUserOp.sender is the minimalAccount address itself.
        assertTrue(signer == minimalAccount.owner());
        console.log("Signer address is: ", signer);
        console.log("Packed address is: ", packedSignedUserOp.sender);
    }

    function test__ValidationOfUserOpSucceeds() public {
        // Arrange
        // Prepare what is to be executed
        address dest = address(usdc);
        uint256 value = 0; // No ether to send along
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(minimalAccount), AMOUNT);

        // Encode the calldata that EntryPoint call the execute function on our Minimal Account with
        bytes memory executeCallData =
            abi.encodeWithSelector(MinimalAccount.execute.selector, dest, value, functionData);

        // Generate the actual payload that is send to the  entrypoint contract. i.e, the PackedUserOperation send to
        // the alt-mempool
        PackedUserOperation memory packedSignedUserOp = sendPackedUserOp.generateSignedPackedUserOperation(
            executeCallData, helperConfig.getConfig(), address(minimalAccount)
        );

        // Extract the hash from the signed and packed userOpHash
        bytes32 userOpHashWithoutSig =
            IEntryPoint(helperConfig.getConfig().entryPoint).getUserOpHash(packedSignedUserOp);

        // prefund minimalAccount with 1 ether. Note this is only for test.
        uint256 missingFunds = 1e18;
        // Fund the AA MinimalAccount contract to be able to pay the funds
        vm.deal(address(minimalAccount), 1 ether);

        // Act by calling `validateUserOp()`
        // Only EntryPoint or owner of the AA can call validateUserOp()
        vm.prank(helperConfig.getConfig().entryPoint);
        uint256 validationData = minimalAccount.validateUserOp(packedSignedUserOp, userOpHashWithoutSig, missingFunds);

        // Assert that validation passed. i.e., SIG_VALIDATION_SUCCESS uint256 value is zero - for simplicity in this
        // AA, only the validation of success value which is zero is checked.

        assertEq(validationData, 0);
    }

    function test__AnyoneCanRelayOffchainSignedMessageToEntryPointWhichExecutesAccountCommandsOnMinimalAccount()
        public
    {
        // Arrange
        // At the start, minimalAccount has zero  usdc tokens
        assertEq(usdc.balanceOf(address(minimalAccount)), 0);
        // Prepare what is to be executed
        address dest = address(usdc);
        uint256 value = 0; // No ether to send along
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(minimalAccount), AMOUNT);

        // Encode the calldata that EntryPoint call the execute function on our Minimal Account with
        bytes memory executeCallData =
            abi.encodeWithSelector(MinimalAccount.execute.selector, dest, value, functionData);

        // Generate the actual payload that is send to the  entrypoint contract. i.e, the PackedUserOperation send to
        // the alt-mempool
        PackedUserOperation memory packedSignedUserOp = sendPackedUserOp.generateSignedPackedUserOperation(
            executeCallData, helperConfig.getConfig(), address(minimalAccount)
        );

        // prefund minimalAccount with 1 ether. Note this is only for test.
        // Fund the AA MinimalAccount contract to be able to pay the funds
        vm.deal(address(minimalAccount), 1 ether);

        // HandleOps expects userOps in an array
        PackedUserOperation[] memory userOps = new PackedUserOperation[](1);
        userOps[0] = packedSignedUserOp;

        // Act
        // Any user can submit the userOp to the alt mempool via handleOps and get compensated via fees
        vm.prank(randomUser);
        IEntryPoint(helperConfig.getConfig().entryPoint).handleOps(userOps, payable(randomUser));

        // Assert
        // the minimalAccount usdc balance should increase.
        assertEq(usdc.balanceOf(address(minimalAccount)), AMOUNT);
    }

}
