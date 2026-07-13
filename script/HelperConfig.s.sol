// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Script} from "forge-std/Script.sol";

contract HelperConfig is Script {

    error HelperConfig__InvalidChainId();

    // Struct for holding the Entrypoint contract address per Chain
    struct NetworkConfig {
        address entryPoint;
        address account;
    }

    uint256 constant ETH_SEPOLIA_CHAIN_ID = 11_155_111;
    uint256 constant ZKSYNC_SEPOLIA_CHAIN_ID = 300;
    uint256 constant LOCAL_CHAN_ID = 31_337;
    address constant BURNER_WALLET = 0xda2E5DC778F054d7FB2eE00dD65ab5C977903E40;
    address constant DEFAULT_FOUNDRY_SENDER = 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38;

    //  Local anvil config
    NetworkConfig public localNetworkConfig;
    mapping(uint256 chainId => NetworkConfig) public networkConfigs;

    constructor() {
        networkConfigs[ETH_SEPOLIA_CHAIN_ID] = getEthSepoliaConfig();
    }

    function getConfig() public returns (NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }

    function getConfigByChainId(uint256 _chainId) public returns (NetworkConfig memory) {
        if (_chainId == LOCAL_CHAN_ID) return getOrCreateAnvilEthConfig();
        else if (networkConfigs[_chainId].account != address(0)) return networkConfigs[_chainId];
        else revert HelperConfig__InvalidChainId();
    }

    // official entrypoint address for sepolia testnet is 0x5FF137D4b0FDCD49DcA30c7CF57E578a026d2789
    function getEthSepoliaConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({entryPoint: 0x5FF137D4b0FDCD49DcA30c7CF57E578a026d2789, account: BURNER_WALLET});
    }

    // Since zkSync has account abstraction by default, the entryPoint is given as the zero address to
    // act as a placeholder or to indicate reliance on native mechanisms
    function getZkSyncSepoliaConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({entryPoint: address(0), account: BURNER_WALLET});
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        // If the local Anvil Config struct is not empty, return that value. Otherwise deploy a mock EntryPoint contract
        if (localNetworkConfig.account != address(0)) return localNetworkConfig;

        // Otherwise deploy the mock EntryPoint
        return NetworkConfig({entryPoint: address(0), account: DEFAULT_FOUNDRY_SENDER});
    }

}
