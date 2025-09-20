"use client";

import { useState } from "react";
import type { NextPage } from "next";
import { encodeFunctionData, formatEther, parseEther } from "viem";
import { useAccount, useChainId } from "wagmi";
import { Address } from "~~/components/scaffold-eth";
import { useScaffoldEventHistory, useScaffoldWriteContract } from "~~/hooks/scaffold-eth";
import {
  AAVE_ABI,
  AAVE_POOL_ADDRESS,
  type Action,
  BURST_RECIPES,
  MONAD_TESTNET_ID,
  WETH_ABI,
  WETH_ADDRESS,
} from "~~/utils/constants";

const Home: NextPage = () => {
  const { address: connectedAddress } = useAccount();
  const chainId = useChainId();
  const [ethAmount, setEthAmount] = useState("");
  const [isExecuting, setIsExecuting] = useState(false);
  const [lastTxHash, setLastTxHash] = useState<string>("");

  // 合约交互 hook
  const { writeContractAsync: executeActions, isMining } = useScaffoldWriteContract("BurstExecutor");

  // 监听合约事件
  const { data: executedEvents } = useScaffoldEventHistory({
    contractName: "BurstExecutor",
    eventName: "Executed",
    fromBlock: 0n,
  });

  // 暂时注释掉 ActionExecuted 事件，只使用 Executed 事件
  // const { data: actionEvents } = useScaffoldEventHistory({
  //   contractName: "BurstExecutor",
  //   eventName: "ActionExecuted",
  //   fromBlock: 0n,
  // });

  // 检查是否在正确的网络 (本地开发环境使用 31337)
  const isCorrectNetwork = chainId === 31337 || chainId === MONAD_TESTNET_ID;

  // 创建 Burst 操作
  const createBurstActions = (amount: bigint, userAddress: string): Action[] => {
    return [
      {
        target: WETH_ADDRESS,
        data: encodeFunctionData({
          abi: WETH_ABI,
          functionName: "deposit",
        }),
        value: amount,
      },
      {
        target: WETH_ADDRESS,
        data: encodeFunctionData({
          abi: WETH_ABI,
          functionName: "approve",
          args: [AAVE_POOL_ADDRESS, amount],
        }),
        value: 0n,
      },
      {
        target: AAVE_POOL_ADDRESS,
        data: encodeFunctionData({
          abi: AAVE_ABI,
          functionName: "supply",
          args: [WETH_ADDRESS, amount, userAddress, 0],
        }),
        value: 0n,
      },
    ];
  };

  // 执行 Burst 操作
  const handleExecuteBurst = async () => {
    if (!connectedAddress || !ethAmount || !isCorrectNetwork) return;

    try {
      setIsExecuting(true);
      setLastTxHash("");

      const amount = parseEther(ethAmount);
      const actions = createBurstActions(amount, connectedAddress);

      console.log("Executing Burst actions:", actions);

      // 执行交易
      const result = await executeActions({
        functionName: "execute",
        args: [actions],
        value: amount,
      });

      if (result) {
        setLastTxHash(result);
        console.log("Burst execution completed! Tx hash:", result);
      }
    } catch (error) {
      console.error("Burst execution failed:", error);
      // 这里可以添加更详细的错误处理和用户提示
    } finally {
      setIsExecuting(false);
    }
  };

  return (
    <>
      <div className="flex items-center flex-col grow pt-10">
        <div className="px-5 max-w-2xl w-full">
          {/* 标题部分 */}
          <div className="text-center mb-8">
            <h1 className="text-4xl font-bold mb-4 bg-gradient-to-r from-blue-600 to-purple-600 bg-clip-text text-transparent">
              🚀 Burst MVP
            </h1>
            <p className="text-lg text-gray-600 mb-2">{BURST_RECIPES.ETH_TO_AAVE.description}</p>
            <p className="text-sm text-gray-500">原子化 DeFi 操作 - 一个交易完成多个步骤</p>
          </div>

          {/* 连接状态 */}
          <div className="bg-base-200 rounded-lg p-4 mb-6">
            <div className="flex justify-between items-center mb-2">
              <span className="font-medium">连接地址:</span>
              <Address address={connectedAddress} />
            </div>
            <div className="flex justify-between items-center">
              <span className="font-medium">网络状态:</span>
              <span
                className={`px-2 py-1 rounded text-sm ${
                  isCorrectNetwork ? "bg-green-100 text-green-800" : "bg-red-100 text-red-800"
                }`}
              >
                {isCorrectNetwork ? "✅ 网络已连接" : "❌ 请切换到正确网络"}
              </span>
            </div>
          </div>

          {/* 操作界面 */}
          <div className="bg-white rounded-xl shadow-lg p-6 mb-6">
            <h2 className="text-xl font-semibold mb-4">{BURST_RECIPES.ETH_TO_AAVE.name}</h2>

            {/* 操作步骤说明 */}
            <div className="bg-blue-50 rounded-lg p-4 mb-6">
              <h3 className="font-medium mb-2">操作步骤:</h3>
              <ol className="text-sm space-y-1">
                {BURST_RECIPES.ETH_TO_AAVE.steps.map((step, index) => (
                  <li key={index}>
                    {index + 1}️⃣ {step}
                  </li>
                ))}
              </ol>
            </div>

            {/* 输入框 */}
            <div className="mb-6">
              <label className="block text-sm font-medium mb-2">ETH 数量</label>
              <div className="relative">
                <input
                  type="number"
                  step="0.01"
                  min="0"
                  placeholder="0.01"
                  className="input input-bordered w-full pr-16"
                  value={ethAmount}
                  onChange={e => setEthAmount(e.target.value)}
                  disabled={isExecuting || isMining}
                />
                <span className="absolute right-3 top-1/2 transform -translate-y-1/2 text-gray-500">ETH</span>
              </div>
              <p className="text-xs text-gray-500 mt-1">建议使用小额测试，如 0.01 ETH</p>
            </div>

            {/* 执行按钮 */}
            <button
              className={`btn w-full ${
                !connectedAddress || !ethAmount || !isCorrectNetwork || isExecuting || isMining
                  ? "btn-disabled"
                  : "btn-primary"
              }`}
              onClick={handleExecuteBurst}
              disabled={!connectedAddress || !ethAmount || !isCorrectNetwork || isExecuting || isMining}
            >
              {isExecuting || isMining ? (
                <>
                  <span className="loading loading-spinner loading-sm"></span>
                  执行中...
                </>
              ) : !connectedAddress ? (
                "请连接钱包"
              ) : !isCorrectNetwork ? (
                "请切换到正确网络"
              ) : !ethAmount ? (
                "请输入 ETH 数量"
              ) : (
                "🚀 执行 Burst 操作"
              )}
            </button>

            {/* 最近交易哈希 */}
            {lastTxHash && (
              <div className="mt-4 p-3 bg-green-50 rounded-lg">
                <p className="text-sm font-medium text-green-800 mb-1">交易已提交!</p>
                <p className="text-xs text-green-600 break-all">交易哈希: {lastTxHash}</p>
              </div>
            )}
          </div>

          {/* 交易历史 */}
          {executedEvents && executedEvents.length > 0 && (
            <div className="bg-white rounded-xl shadow-lg p-6">
              <h2 className="text-xl font-semibold mb-4">交易历史</h2>
              <div className="space-y-3">
                {executedEvents
                  .slice(-5)
                  .reverse()
                  .map((event, index) => (
                    <div key={index} className="bg-gray-50 rounded-lg p-3">
                      <div className="flex justify-between items-center mb-2">
                        <span className="font-medium">Burst 执行</span>
                        <span className="text-sm text-gray-500">{event.args.actionsCount?.toString()} 个操作</span>
                      </div>
                      <div className="text-sm text-gray-600">
                        <div>
                          用户: <Address address={event.args.user} />
                        </div>
                        <div>总价值: {formatEther(event.args.totalValue || 0n)} ETH</div>
                        <div>区块: {event.blockNumber?.toString()}</div>
                      </div>
                    </div>
                  ))}
              </div>
            </div>
          )}

          {/* 调试信息 */}
          {process.env.NODE_ENV === "development" && (
            <div className="mt-6 p-4 bg-gray-100 rounded-lg text-xs">
              <h3 className="font-medium mb-2">调试信息:</h3>
              <p>Chain ID: {chainId}</p>
              <p>WETH Address: {WETH_ADDRESS}</p>
              <p>Aave Pool Address: {AAVE_POOL_ADDRESS}</p>
              <p>Connected: {connectedAddress ? "Yes" : "No"}</p>
              <p>Correct Network: {isCorrectNetwork ? "Yes" : "No"}</p>
            </div>
          )}
        </div>
      </div>
    </>
  );
};

export default Home;
