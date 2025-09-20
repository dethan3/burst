# Burst MVP 开发计划

> 目标：在一个专注的下午（4-5小时）内，从零开始完成一个功能性的、可公开演示的 Burst MVP

## 项目概述

### 核心功能
构建一个单页面 Web 应用，用户可以通过一次交易完成"将 ETH 兑换为 WETH，并存入 Aave"的原子化 DeFi 操作。

### 技术架构
- **合约层**: Foundry + Solidity (BurstExecutor.sol)
- **前端层**: scaffold-eth-2 + Next.js + wagmi + TailwindCSS
- **部署网络**: Monad 测试网 (备选：本地主网分叉)

## 开发环境配置

### 必需工具
- Node.js (v18+)
- Yarn
- Git
- Foundry
- MetaMask 钱包

### 环境变量配置
```bash
# .env
NEXT_PUBLIC_MONAD_RPC_URL=https://testnet-rpc.monad.xyz/
NEXT_PUBLIC_CHAIN_ID=10143
NEXT_PUBLIC_WETH_ADDRESS=0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2
NEXT_PUBLIC_AAVE_POOL_ADDRESS=0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2
DEPLOYER_PRIVATE_KEY=0x...
```

### 网络配置
```typescript
// monad testnet 配置
const monadTestnet = {
  id: 10143,
  name: 'Monad Testnet',
  network: 'monad-testnet',
  nativeCurrency: { name: 'Monad', symbol: 'MON', decimals: 18 },
  rpcUrls: {
    default: { http: ['https://testnet-rpc.monad.xyz/'] },
    public: { http: ['https://testnet-rpc.monad.xyz/'] }
  },
  blockExplorers: {
    default: { name: 'Monad Explorer', url: 'https://testnet.monadexplorer.com/' }
  }
}
```

## Phase 0: 准备工作 (30分钟)

> **关键**: 在开始计时前必须完成，这是成功的前提

| 任务 | 具体步骤 | 产出 |
|------|----------|------|
| **环境搭建** | 1. 验证工具安装<br>2. 配置 MetaMask 连接 Monad 测试网<br>3. 从水龙头获取测试 ETH | 开发环境就绪 + 测试资产 |
| **项目初始化** | 1. `git clone https://github.com/scaffold-eth/scaffold-eth-2.git burst`<br>2. `cd burst && yarn install`<br>3. 配置网络和环境变量 | 本地 scaffold-eth 项目 |
| **关键信息收集** | 1. 确认 Monad 测试网 WETH 和 Aave 地址<br>2. 验证合约 ABI 和函数签名<br>3. 编写 callData 编码脚本进行预演<br>4. 通过 `eth_call` 验证交互可行性 | 地址清单 + 验证脚本 |

### 风险管理策略
- **Plan A**: 使用 Monad 测试网真实地址 (优先)
- **Plan B**: 本地主网分叉 + 真实 Aave/WETH 地址
- **Plan C**: 部署模拟合约进行概念验证

## 开发时间表 (4小时倒计时)

### 第一小时: 智能合约开发

| 时间 | 任务 | 技术要点 | 验收标准 |
|------|------|----------|----------|
| **0:00-0:30** | **BurstExecutor 合约编写** | **核心结构**:<br>```solidity<br>struct Action {<br>    address target;<br>    bytes data;<br>    uint256 value;<br>}<br><br>function execute(Action[] calldata actions) <br>    external payable returns (bytes[] memory results)<br>```<br><br>**关键特性**:<br>- OpenZeppelin ReentrancyGuard<br>- Address.functionCallWithValue 进行低级调用<br>- 正确的错误冒泡机制<br>- 事件记录每个 Action 执行结果 | 合约编译通过，逻辑清晰 |
| **0:30-1:00** | **测试与部署** | **测试覆盖**:<br>- 成功路径: 3步操作完整执行<br>- 失败回滚: 任一步骤失败整体回滚<br>- Value 传递: ETH 正确分配给各 Action<br>- 事件触发: ActionExecuted 正确记录<br><br>**部署脚本**:<br>```bash<br>yarn deploy --network monad_testnet<br>``` | 合约成功部署，获得合约地址 |

#### 合约实现细节
```solidity
// 事件定义
event Executed(address indexed user, uint256 actionsCount, uint256 totalValue);
event ActionExecuted(
    uint256 indexed actionIndex,
    address indexed target,
    bytes data,
    uint256 value,
    bytes result
);

// 错误处理
error ActionFailed(uint256 actionIndex, bytes reason);
error InsufficientValue(uint256 required, uint256 provided);

// 残留 ETH 返还 (可选)
function _returnDust() private {
    uint256 balance = address(this).balance;
    if (balance > 0) {
        payable(msg.sender).transfer(balance);
    }
}
```

### 第二、三小时: 前端开发

| 时间 | 任务 | 技术实现 | 验收标准 |
|------|------|----------|----------|
| **1:00-1:30** | **UI 布局** | **页面结构** (`packages/nextjs/app/page.tsx`):<br>- 清理默认组件<br>- TailwindCSS 现代化设计<br>- 响应式布局<br>- 输入框 + 执行按钮 | 静态页面完整展示 |
| **1:30-2:30** | **核心交互逻辑** | **关键实现**:<br>```typescript<br>// callData 编码<br>const wethInterface = new ethers.Interface(WETH_ABI);<br>const aaveInterface = new ethers.Interface(AAVE_ABI);<br><br>const actions: Action[] = [<br>  {<br>    target: WETH_ADDRESS,<br>    data: wethInterface.encodeFunctionData("deposit"),<br>    value: parseEther(ethAmount)<br>  },<br>  {<br>    target: WETH_ADDRESS,<br>    data: wethInterface.encodeFunctionData("approve", [AAVE_POOL, parseEther(ethAmount)]),<br>    value: 0<br>  },<br>  {<br>    target: AAVE_POOL_ADDRESS,<br>    data: aaveInterface.encodeFunctionData("supply", [WETH_ADDRESS, parseEther(ethAmount), userAddress, 0]),<br>    value: 0<br>  }<br>];<br><br>// 预检查<br>await publicClient.call({<br>  account: address,<br>  to: burstExecutorAddress,<br>  data: encodeFunctionData({<br>    abi: BurstExecutorABI,<br>    functionName: "execute",<br>    args: [actions]<br>  }),<br>  value: parseEther(ethAmount)<br>});<br>```<br><br>**状态管理**:<br>- `useState` 管理输入和加载状态<br>- `useScaffoldContractWrite` 执行交易 | MetaMask 正确弹出交易请求 |
| **2:30-3:00** | **状态反馈与优化** | **用户体验增强**:<br>- 加载状态: `isLoading` 禁用按钮<br>- 交易监听: `useWaitForTransaction`<br>- 成功反馈: 区块浏览器链接<br>- 事件展示: ActionExecuted 日志<br>- 网络守卫:<br>```typescript<br>const isWrongNetwork = chain?.id !== MONAD_TESTNET_ID;<br>if (isWrongNetwork) {<br>  return <button disabled>请切换到 Monad 测试网</button>;<br>}<br>``` | 完整的用户反馈流程 |

### 第四小时: 集成测试与部署

| 时间 | 任务 | 执行步骤 | 验收标准 |
|------|------|----------|----------|
| **3:00-3:45** | **端到端测试** | 1. 完整用户流程测试 (0.01 ETH)<br>2. 验证区块浏览器交易记录<br>3. 检查 aWETH 余额变化<br>4. 截图保存证据材料<br>5. 记录交易哈希和事件日志 | Demo 流程无 Bug，结果符合预期 |
| **3:45-4:00** | **公开部署** | 1. 代码推送到 GitHub<br>2. Vercel/Netlify 自动部署<br>3. 环境变量配置<br>4. 生成公开访问 URL | 任何人可访问的演示链接 |

## 最终交付成果

### 核心交付物
- **智能合约**: 部署在 Monad 测试网的 BurstExecutor.sol
- **前端应用**: 部署在 Vercel/Netlify 的单页面应用
- **演示脚本**: 向他人展示 MVP 核心价值的指导文档
- **证据材料**: 交易哈希、事件截图、区块浏览器链接

### 技术文档
- 合约 ABI 和地址清单
- 前端集成指南
- 测试用例和验证脚本
- 部署和配置说明

## 技术规范

### 合约接口标准
```solidity
interface IBurstExecutor {
    struct Action {
        address target;
        bytes data;
        uint256 value;
    }
    
    function execute(Action[] calldata actions) 
        external payable returns (bytes[] memory results);
        
    event Executed(address indexed user, uint256 actionsCount, uint256 totalValue);
    event ActionExecuted(uint256 indexed actionIndex, address indexed target, bytes data, uint256 value, bytes result);
}
```

### 前端集成要求
```typescript
// 必需的 hooks 和工具
import { useScaffoldContractWrite, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";
import { ethers } from "ethers";
import { parseEther } from "viem";

// 网络检查
const { chain } = useAccount();
const isCorrectNetwork = chain?.id === MONAD_TESTNET_ID;

// 合约交互
const { writeAsync, isLoading } = useScaffoldContractWrite({
  contractName: "BurstExecutor",
  functionName: "execute",
});
```

## 风险管理

### 已识别风险与对策
| 风险 | 影响 | 对策 |
|------|------|------|
| **Monad 测试网地址不可用** | 高 | Plan B: 本地主网分叉开发 |
| **区块浏览器不显示内部交易** | 中 | 依赖合约事件作为执行证明 |
| **网络不稳定** | 中 | 增加重试机制和错误处理 |
| **Gas 费用估算错误** | 低 | 预留 20% Gas 缓冲 |

### 备选实施方案
**Plan B - 本地主网分叉**:
```bash
# 启动分叉节点
anvil --fork-url $MAINNET_RPC_URL

# 使用真实地址
WETH_ADDRESS=0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2
AAVE_POOL_ADDRESS=0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2