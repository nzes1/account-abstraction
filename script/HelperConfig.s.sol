// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {EntryPoint} from "account-abstraction/core/EntryPoint.sol";
import {Script, console2} from "forge-std/Script.sol";

/// @title Helper configuration for network entrypoint and account settings
/// @notice Provides network-specific configuration for local Anvil, Ethereum Sepolia, and zkSync Sepolia
contract HelperConfig is Script {

    /// @notice Thrown when a requested chain ID is not supported by this helper
    error HelperConfig__InvalidChainId();

    /// @notice Network configuration values used by deployment scripts and tests
    struct NetworkConfig {
        address entryPoint;
        address account;
    }

    uint256 constant ETH_SEPOLIA_CHAIN_ID = 11_155_111;
    uint256 constant ZKSYNC_SEPOLIA_CHAIN_ID = 300;
    uint256 constant LOCAL_CHAIN_ID = 31_337;
    address constant BURNER_WALLET = 0xda2E5DC778F054d7FB2eE00dD65ab5C977903E40;
    address constant DEFAULT_FOUNDRY_SENDER = 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38;
    string constant ANVIL_MNEMONIC = "test test test test test test test test test test test junk";

    /// @notice Cached local network configuration for Anvil deployments
    NetworkConfig public localNetworkConfig;

    /// @notice Stores configuration for each supported chain ID
    mapping(uint256 chainId => NetworkConfig) public networkConfigs;

    constructor() {
        networkConfigs[ETH_SEPOLIA_CHAIN_ID] = getEthSepoliaConfig();
    }

    /// @notice Returns the configuration for the currently selected chain
    /// @return The network configuration for `block.chainid`
    function getConfig() public returns (NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }

    /// @notice Returns the configuration for a given chain ID
    /// @param _chainId The chain ID to resolve
    /// @return The network configuration for the requested chain
    function getConfigByChainId(uint256 _chainId) public returns (NetworkConfig memory) {
        if (_chainId == LOCAL_CHAIN_ID) return getOrCreateAnvilEthConfig();
        else if (networkConfigs[_chainId].account != address(0)) return networkConfigs[_chainId];
        else revert HelperConfig__InvalidChainId();
    }

    /// @notice Returns the hardcoded Ethereum Sepolia entrypoint and burner account
    /// @return The Sepolia network configuration
    function getEthSepoliaConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({entryPoint: 0x5FF137D4b0FDCD49DcA30c7CF57E578a026d2789, account: BURNER_WALLET});
    }

    /// @notice Returns the zkSync Sepolia configuration with no external entrypoint
    /// @return The zkSync Sepolia network configuration
    function getZkSyncSepoliaConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({entryPoint: address(0), account: BURNER_WALLET});
    }

    /// @notice Returns a cached local Anvil config or deploys a mock EntryPoint and caches it
    /// @dev Uses `deriveRememberKey` with the local Anvil mnemonic to unlock the first default Anvil account
    ///      and deploy a mock `EntryPoint` from that address if no cached config exists.
    /// @return The local network configuration for Anvil
    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        // If the local Anvil Config struct is not empty, return that value. Otherwise deploy a mock EntryPoint contract
        if (localNetworkConfig.account != address(0)) return localNetworkConfig;

        // Otherwise deploy the mock EntryPoint

        // To use Anvil's first default account
        // (0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266) as the signer, we need its
        // private key. Since Anvil's default mnemonic is known, we can derive both
        // the address and its private key.
        //
        // The default account above corresponds to index 0 in the HD wallet path:
        // m/44'/60'/0'/0/<index>
        //
        // `deriveRememberKey` derives the (address, private key) pair and
        // automatically registers it with Foundry's cheatcode VM. As a result, the
        // private key does not need to be stored or passed to `vm.sign` later.
        // Foundry remembers the key internally, so subsequent signing operations can
        // simply use the derived address.
        (address anvilAddr,) = deriveRememberKey(ANVIL_MNEMONIC, 0);
        console2.log("Deploying Mocks ...");
        vm.startBroadcast(anvilAddr);
        EntryPoint entryPoint = new EntryPoint();
        vm.stopBroadcast();

        localNetworkConfig = NetworkConfig({entryPoint: address(entryPoint), account: anvilAddr});

        return localNetworkConfig;
    }

}
