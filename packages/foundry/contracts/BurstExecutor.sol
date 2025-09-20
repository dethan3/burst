//SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Address.sol";
import "forge-std/console.sol";

/**
 * @title BurstExecutor
 * @notice 原子化 DeFi 操作执行器，支持在单个交易中执行多个操作
 * @dev 使用低级调用执行任意合约交互，支持 ETH 传递和错误冒泡
 * @author Burst Team
 */
contract BurstExecutor is ReentrancyGuard {
    using Address for address;

    // 操作结构体
    struct Action {
        address target;     // 目标合约地址
        bytes data;        // 调用数据
        uint256 value;     // 发送的 ETH 数量
    }

    // 事件定义
    event Executed(
        address indexed user, 
        uint256 actionsCount, 
        uint256 totalValue
    );
    
    event ActionExecuted(
        uint256 indexed actionIndex,
        address indexed target,
        bytes data,
        uint256 value,
        bytes result
    );

    // 自定义错误
    error ActionFailed(uint256 actionIndex, bytes reason);
    error InsufficientValue(uint256 required, uint256 provided);

    /**
     * @notice 执行一系列原子化操作
     * @param actions 要执行的操作数组
     * @return results 每个操作的返回数据
     */
    function execute(Action[] calldata actions) 
        external 
        payable 
        nonReentrant 
        returns (bytes[] memory results) 
    {
        require(actions.length > 0, "No actions provided");
        
        // 计算所需的总 ETH
        uint256 totalRequired = 0;
        for (uint256 i = 0; i < actions.length; i++) {
            totalRequired += actions[i].value;
        }
        
        // 检查发送的 ETH 是否足够
        if (msg.value < totalRequired) {
            revert InsufficientValue(totalRequired, msg.value);
        }

        // 初始化结果数组
        results = new bytes[](actions.length);
        
        // 执行每个操作
        for (uint256 i = 0; i < actions.length; i++) {
            Action calldata action = actions[i];
            
            console.log("Executing action", i);
            console.log("Target:", action.target);
            console.log("Value:", action.value);
            
            try this._executeAction(action.target, action.data, action.value) returns (bytes memory result) {
                results[i] = result;
                
                emit ActionExecuted(
                    i,
                    action.target,
                    action.data,
                    action.value,
                    result
                );
            } catch (bytes memory reason) {
                revert ActionFailed(i, reason);
            }
        }
        
        // 返还剩余的 ETH
        _returnDust();
        
        emit Executed(msg.sender, actions.length, totalRequired);
    }

    /**
     * @notice 内部函数：执行单个操作
     * @param target 目标合约地址
     * @param data 调用数据
     * @param value ETH 数量
     * @return result 调用结果
     */
    function _executeAction(
        address target, 
        bytes calldata data, 
        uint256 value
    ) external returns (bytes memory result) {
        // 只能被自己调用（用于错误处理）
        require(msg.sender == address(this), "Only self");
        
        // 执行低级调用
        result = target.functionCallWithValue(data, value);
    }

    /**
     * @notice 返还剩余的 ETH 给调用者
     */
    function _returnDust() private {
        uint256 balance = address(this).balance;
        if (balance > 0) {
            console.log("Returning dust:", balance);
            (bool success, ) = payable(msg.sender).call{value: balance}("");
            require(success, "Failed to return dust");
        }
    }

    /**
     * @notice 允许合约接收 ETH
     */
    receive() external payable {}

    /**
     * @notice 紧急提取函数（仅用于测试，生产环境应移除）
     */
    function emergencyWithdraw() external {
        payable(msg.sender).transfer(address(this).balance);
    }
}
