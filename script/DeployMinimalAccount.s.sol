// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Script} from "forge-std/Script.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {MinimalAccount} from "src/ethereum/MinimalAccount.sol";

/// @title DeployMinimalAccount
/// @notice Deploys a MinimalAccount instance and transfers ownership to the caller after deployment.
contract DeployMinimalAccount is Script {

    /// @notice Entry point for the deployment script.
    function run() public {}

    /// @notice Deploys the account contract using the configured network parameters.
    /// @return helperConfig The helper configuration used to resolve network settings.
    /// @return minimalAccount The deployed MinimalAccount instance.
    function deployMinimalAccount() public returns (HelperConfig, MinimalAccount) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory networkConfig = helperConfig.getConfig();

        /// @notice Broadcasts the deployment from the configured account and transfers ownership to the caller.
        vm.startBroadcast(networkConfig.account);
        MinimalAccount minimalAccount = new MinimalAccount(networkConfig.entryPoint);
        // No need to transfer ownership really as the owner is already the deployer. But for explicity, we can
        // transfer ownership
        minimalAccount.transferOwnership(networkConfig.account);
        vm.stopBroadcast();

        return (helperConfig, minimalAccount);
    }

}
