// 网络配置
export const MONAD_TESTNET_ID = 10143;

// 合约地址 (使用以太坊主网地址作为参考，实际部署时需要更新为 Monad 测试网地址)
export const WETH_ADDRESS = "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2";
export const AAVE_POOL_ADDRESS = "0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2";

// WETH ABI (完整对象格式)
export const WETH_ABI = [
  {
    inputs: [],
    name: "deposit",
    outputs: [],
    stateMutability: "payable",
    type: "function",
  },
  {
    inputs: [
      { name: "spender", type: "address" },
      { name: "amount", type: "uint256" },
    ],
    name: "approve",
    outputs: [{ name: "", type: "bool" }],
    stateMutability: "nonpayable",
    type: "function",
  },
  {
    inputs: [{ name: "account", type: "address" }],
    name: "balanceOf",
    outputs: [{ name: "", type: "uint256" }],
    stateMutability: "view",
    type: "function",
  },
  {
    inputs: [
      { name: "to", type: "address" },
      { name: "amount", type: "uint256" },
    ],
    name: "transfer",
    outputs: [{ name: "", type: "bool" }],
    stateMutability: "nonpayable",
    type: "function",
  },
] as const;

// Aave Pool ABI (完整对象格式)
export const AAVE_ABI = [
  {
    inputs: [
      { name: "asset", type: "address" },
      { name: "amount", type: "uint256" },
      { name: "onBehalfOf", type: "address" },
      { name: "referralCode", type: "uint16" },
    ],
    name: "supply",
    outputs: [],
    stateMutability: "nonpayable",
    type: "function",
  },
  {
    inputs: [
      { name: "asset", type: "address" },
      { name: "amount", type: "uint256" },
      { name: "to", type: "address" },
    ],
    name: "withdraw",
    outputs: [{ name: "", type: "uint256" }],
    stateMutability: "nonpayable",
    type: "function",
  },
] as const;

// BurstExecutor Action 类型定义
export interface Action {
  target: string;
  data: `0x${string}`;
  value: bigint;
}

// 预设的操作模板
export const BURST_RECIPES = {
  ETH_TO_AAVE: {
    name: "ETH → WETH → Aave",
    description: "将 ETH 转换为 WETH 并存入 Aave 获得收益",
    steps: ["将 ETH 转换为 WETH", "授权 Aave 使用 WETH", "将 WETH 存入 Aave 获得 aWETH"],
  },
} as const;
