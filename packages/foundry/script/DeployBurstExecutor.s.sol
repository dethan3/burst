//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import { BurstExecutor } from "../contracts/BurstExecutor.sol";

/**
 * @notice Deployment script for BurstExecutor contract
 * @dev Run with: yarn deploy --file DeployBurstExecutor.s.sol
 */
contract DeployBurstExecutor is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        // Deploy BurstExecutor
        BurstExecutor burstExecutor = new BurstExecutor();
        console.logString(
            string.concat(
                "BurstExecutor deployed at: ", 
                vm.toString(address(burstExecutor))
            )
        );

        // Add to deployments for export
        deployments.push(Deployment({ name: "BurstExecutor", addr: address(burstExecutor) }));
    }

    function test() public {}
}