# 🚀 Burst MVP - 原子化 DeFi 操作

Burst MVP 是一个在 Monad 测试网上运行的原子化 DeFi 操作演示项目。用户可以通过一个交易完成 ETH → WETH → Aave 存款的完整流程。

## 🎯 项目特性

- **原子化操作**: 在单个交易中完成多个 DeFi 操作
- **错误回滚**: 任何步骤失败都会回滚整个交易
- **事件追踪**: 完整的事件日志用于操作追踪
- **现代化 UI**: 基于 Next.js + TailwindCSS 的响应式界面
- **类型安全**: 完整的 TypeScript 支持

## 🏗️ 技术架构

### 智能合约层
- **BurstExecutor.sol**: 核心执行器合约
- **OpenZeppelin**: 安全库 (ReentrancyGuard, Address)
- **Foundry**: 开发和测试框架

### 前端层
- **Next.js 14**: React 框架
- **wagmi**: 以太坊交互库
- **viem**: 底层以太坊客户端
- **TailwindCSS**: 样式框架

## 🚀 快速开始

### 1. 环境准备

确保已安装以下工具：
```bash
# Node.js (v18+)
node --version

# Yarn
yarn --version

# Foundry
forge --version
```

### 2. 项目安装

```bash
# 克隆项目
git clone <repository-url>
cd burst

# 安装依赖
yarn install
```

### 3. 环境配置

#### 前端配置
```bash
# 复制环境变量文件
cp packages/nextjs/.env.example packages/nextjs/.env.local

# 编辑配置文件
# packages/nextjs/.env.local
NEXT_PUBLIC_MONAD_RPC_URL=https://testnet-rpc.monad.xyz/
NEXT_PUBLIC_CHAIN_ID=10143
NEXT_PUBLIC_WETH_ADDRESS=0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2
NEXT_PUBLIC_AAVE_POOL_ADDRESS=0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2
```

#### 合约配置
```bash
# 复制环境变量文件
cp packages/foundry/.env.example packages/foundry/.env

# 生成部署账户
yarn generate

# 编辑配置文件 (DEPLOYER_PRIVATE_KEY 会自动填充)
# packages/foundry/.env
MONAD_RPC_URL=https://testnet-rpc.monad.xyz/
MONAD_CHAIN_ID=10143
```

### 4. 合约部署

#### 选项 A: 部署到 Monad 测试网
```bash
# 确保有测试网 ETH
# 部署合约
yarn deploy --network monad_testnet
```

#### 选项 B: 本地开发 (主网分叉)
```bash
# 启动本地分叉节点
anvil --fork-url https://eth-mainnet.alchemyapi.io/v2/YOUR_API_KEY

# 新终端窗口 - 部署合约
yarn deploy --network localhost
```

### 5. 启动前端

```bash
# 启动开发服务器
yarn start

# 访问 http://localhost:3000
```

## 🧪 测试

### 合约测试
```bash
# 运行所有测试
cd packages/foundry
forge test

# 运行特定测试
forge test --match-test testSuccessfulExecution

# 详细输出
forge test -vvv
```

### 测试覆盖
- ✅ 成功执行路径
- ✅ 失败回滚机制
- ✅ ETH 值传递
- ✅ 事件触发
- ✅ 残留 ETH 返还

## 📱 使用指南

### 1. 连接钱包
- 使用 MetaMask 或其他兼容钱包
- 切换到 Monad 测试网 (Chain ID: 10143)

### 2. 获取测试 ETH
- 访问 Monad 测试网水龙头
- 获取一些测试 ETH

### 3. 执行 Burst 操作
- 输入要操作的 ETH 数量 (建议 0.01 ETH)
- 点击 "🚀 执行 Burst 操作"
- 确认 MetaMask 交易

### 4. 查看结果
- 交易成功后查看交易历史
- 在区块浏览器中查看详细信息
- 检查 aWETH 余额变化

## 🔧 开发指南

### 项目结构
```
burst/
├── packages/
│   ├── foundry/          # 智能合约
│   │   ├── contracts/    # 合约源码
│   │   ├── test/         # 合约测试
│   │   └── script/       # 部署脚本
│   └── nextjs/           # 前端应用
│       ├── app/          # Next.js 页面
│       ├── components/   # React 组件
│       └── utils/        # 工具函数
├── DEV_Plan.md          # 开发计划
└── BURST_README.md      # 项目说明
```

### 添加新操作

1. **扩展合约**:
```solidity
// 在 BurstExecutor.sol 中添加新的操作逻辑
function executeCustomAction(Action[] calldata actions) external payable {
    // 自定义逻辑
}
```

2. **更新前端**:
```typescript
// 在 utils/constants.ts 中添加新的操作模板
export const NEW_RECIPE = {
  name: "新操作",
  description: "操作描述",
  steps: ["步骤1", "步骤2"]
};
```

3. **添加测试**:
```solidity
// 在 test/BurstExecutor.t.sol 中添加测试用例
function testNewOperation() public {
    // 测试逻辑
}
```

## 🛡️ 安全考虑

- **重入攻击防护**: 使用 OpenZeppelin ReentrancyGuard
- **错误处理**: 完整的错误冒泡和回滚机制
- **权限控制**: 合约无管理员权限，完全去中心化
- **测试覆盖**: 全面的单元测试和集成测试

## 🚨 风险提示

- 这是一个 MVP 演示项目，仅用于测试和学习
- 请勿在主网上使用大额资金
- 合约未经过专业审计
- Monad 测试网可能不稳定

## 📋 待办事项

- [ ] 添加更多 DeFi 协议支持
- [ ] 实现批量操作功能
- [ ] 添加操作历史导出
- [ ] 优化 Gas 使用
- [ ] 添加移动端适配

## 🤝 贡献指南

1. Fork 项目
2. 创建功能分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 打开 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情。

## 🙏 致谢

- [Scaffold-ETH 2](https://scaffoldeth.io/) - 项目脚手架
- [Foundry](https://getfoundry.sh/) - 智能合约开发框架
- [OpenZeppelin](https://openzeppelin.com/) - 安全合约库
- [Monad](https://monad.xyz/) - 高性能区块链平台
