# Burst Demo MVP Product Document

使用 Monad 官方文档推荐的 "scaffold-eth", 用最快速度开发 MVP

## 技术思路

为什么 scaffold-eth 是完美的选择？

极速启动 (Blazing Fast Start): scaffold-eth 已经为您处理了所有繁琐的前端设置工作。您无需从零开始配置 React、Vite、TypeScript、ethers.js、钱包连接库 (WAGMI)、UI 组件库 (TailwindCSS) 等。您只需要 git clone，然后就可以立刻开始编写核心业务逻辑。

无缝的合约集成 (Seamless Contract Integration): 这是它最强大的地方。一旦您部署了智能合约，scaffold-eth 会自动生成与合约交互的 React Hooks（例如 useScaffoldContractWrite, useScaffoldContractRead）。您无需手动编写复杂的 ethers.js 调用代码，只需调用一个简单的 Hook 即可。

开箱即用的组件 (Out-of-the-Box Components): 它内置了钱包连接按钮、地址显示、区块浏览器链接等常用组件。您不需要自己再造轮子，可以直接使用，将全部精力放在 MVP 的核心功能展示上。

最佳实践 (Best Practices): 由于是官方推荐的脚手架，它遵循了社区的最佳实践，能确保您的 MVP 代码结构清晰，未来也易于扩展。

## 产品设计

### 1. MVP 愿景与目标

1.1 宏大愿景
成为 Monad DeFi 生态的并行执行引擎。

1.2 本次 MVP 的唯一目标
在一个简单的网页上，让用户通过一次点击、一次钱包签名，完成一个包含“兑换”和“存款”两个步骤的 DeFi 操作，并能在区块浏览器上验证这确实是一笔原子交易。
我们不追求美观，不追求通用性，只追求核心逻辑的清晰展示。

### 2. MVP 核心用户流程 (The "Aha!" Moment)

这是我们要向观众展示的“魔法”：
用户访问页面： 页面上有一个极其简单的界面，标题是“Burst Demo”。
看到预设“配方”： 界面上清晰地写着这个 Demo 将要执行的操作：
- 步骤 1: 将你输入的 X 个 ETH 兑换成 WETH。
- 步骤 2: 授权 (Approve) WETH 给 Aave 协议。
- 步骤 3: 将所有兑换到的 WETH 存入 Aave 协议赚取利息。

连接钱包： 用户点击“Connect Wallet”按钮，连接他们的 MetaMask。

输入金额： 用户在一个输入框中输入想要操作的 ETH 数量（例如：0.1 ETH）。
执行 Burst： 用户点击大大的“Execute Burst”按钮。
一次签名： MetaMask 弹窗，用户只需要确认一次交易。
见证魔法： 页面显示“交易处理中...”，几秒后变为“成功！”并提供一个区块浏览器的链接。
验证结果： 在区块浏览器上，观众能清楚地看到：
这是一笔单独的交易。
这笔交易的内部调用 (Internal Transactions) 包含了对 WETH 合约、Aave 授权和 Aave 存款的三次成功调用。
用户的钱包余额显示 ETH 减少了，Aave 的存款凭证 (aWETH) 增加了。
这个流程走完，Burst 的核心价值——“将多个操作捆绑成一笔原子交易”——就得到了无可辩驳的证明。

### 3. 功能需求 (Functional Requirements)
3.1 智能合约 (BurstExecutor.sol)
核心结构 (Action):

```solidity
struct Action {
    address target; // 目标合约地址
    bytes callData; // 调用数据
}
```
核心函数 (execute):
function execute(Action[] memory actions) external payable
功能：循环遍历 actions 数组，使用 target.call{...}(callData) 来执行每一个操作。
payable: 必须是 payable 才能接收用户用于第一步操作的 ETH。
MVP 简化： 我们将只实现顺序执行。在 Demo 中，这与并行执行在外部表现上没有区别，但能将合约开发的复杂度降到最低。
ETH 处理: 必须能处理 msg.value。
安全性: 添加 nonReentrant 修饰符防止重入攻击。
3.2 前端 (Single Page Application)
UI 框架: 无所谓，甚至可以用纯 HTML + JavaScript。目标是快。
钱包连接: 使用 ethers.js 实现连接 MetaMask 的功能。显示连接状态和用户地址。
“配方”展示区 (硬编码):
一个静态的文本区域，写死上述“步骤1、2、3”的文字描述。不做成动态的。
输入框:
一个 <input type="number"> 用于接收用户输入的 ETH 数量。
“Execute Burst” 按钮:
核心逻辑: 当点击时，前端的 JavaScript 会：
获取用户输入的 ETH 数量。
为上述三个步骤硬编码生成 callData。例如：
callData1: WETH 合约的 deposit() 函数编码。
callData2: WETH 合约的 approve(AAVE_ADDRESS, amount) 函数编码。
callData3: Aave 合约的 deposit(WETH_ADDRESS, amount, ...) 函数编码。
将这三个 Action 对象打包成一个数组。
调用 ethers.js 来执行我们的 BurstExecutor.sol 合约的 execute 函数，传入 actions 数组和用户输入的 ETH value。
状态显示:
一个简单的文本区域，用于显示“请连接钱包”、“等待签名”、“交易处理中”、“成功！”或“失败！”等状态。

4. 技术栈

智能合约: Solidity, Foundry。

前端: scaffold-eth (内置 Next.JS, RainbowKit, WAGMI, TailwindCSS, ethers.js)。

部署: 在 Monad 测试网上部署合约，并使用 Vercel/Netlify 一键部署前端。

5. “一下午”行动计划 (scaffold-eth 加速版)

这个计划将比之前的版本更高效、更顺畅。

第 1 小时：合约开发与本地测试 (60 分钟)

(30分钟) 编写 BurstExecutor.sol 合约。(无变化)

(30分钟) 使用 Foundry 编写并运行测试脚本，确保合约逻辑 100% 正确。(无变化)

第 2 小时：前端环境搭建与合约集成 (60 分钟)

(15分钟) git clone scaffold-eth 项目，运行 yarn install。

(15分钟) 将您的 BurstExecutor.sol 合约文件放入 packages/hardhat/contracts 目录。

(15分钟) 运行 yarn deploy --network monad_testnet。这个命令会自动编译、部署您的合约，并将合约地址和 ABI (应用程序二进制接口) 更新到前端代码中。

(15分钟) 运行 yarn start，您将看到一个已经可以连接钱包、并能识别到您 BurstExecutor 合约的前端应用。至此，您已经节省了至少1-2小时的配置时间。

第 3 小时：核心 UI 与逻辑开发 (60 分钟)

(20分钟) 打开 packages/nextjs/app/page.tsx 文件。删除掉所有默认的 Demo UI，只留下 Header。然后添加 MVP 所需的静态 UI 元素：标题、硬编码的“配方”描述、一个输入框和一个按钮。

(40分钟) 编写核心按钮逻辑。这是关键步骤：

使用 React 的 useState 来管理输入框中的 ETH 数量。

引入 scaffold-eth 自动生成的 Hook: useScaffoldContractWrite。

配置 Hook:

code
JavaScript
download
content_copy
expand_less

const { writeAsync, isLoading } = useScaffoldContractWrite({
  contractName: "BurstExecutor", // 合约名
  functionName: "execute",       // 函数名
  // args, value 等参数将在点击时动态传入
});

在按钮的 onClick 事件中，构建 actions 数组（target 和 callData 仍需硬编码），然后调用 await writeAsync({ args: [actions], value: parseEther(ethAmount) })。

第 4 小时：联调与展示准备 (60 分钟)

(40分钟) 进行端到端的测试。scaffold-eth 自带的调试界面会清晰地显示交易状态，极大地方便了调试。

(20分钟) 最终检查文案，确保演示流程清晰。将前端一键部署到 Vercel，生成一个可以分享给任何人的公开链接。