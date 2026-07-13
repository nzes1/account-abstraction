// SPDX-License-Identifier; MIT

pragma solidity ^0.8.30;
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {Test} from "forge-std/Test.sol";
import {DeployMinimalAccount} from "script/DeployMinimalAccount.s.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {MinimalAccount} from "src/ethereum/MinimalAccount.sol";

contract MinimalAccountTest is Test {

    HelperConfig helperConfig;
    MinimalAccount minimalAccount;
    ERC20Mock usdc;
    uint256 constant AMOUNT = 1e18;
    address randomUser = makeAddr("Random User Address");

    function setUp() public {
        DeployMinimalAccount deployer = new DeployMinimalAccount();
        (helperConfig, minimalAccount) = deployer.deployMinimalAccount();
        usdc = new ERC20Mock();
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

}
