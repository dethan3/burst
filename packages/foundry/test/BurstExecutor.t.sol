//SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

import "forge-std/Test.sol";
import "../contracts/BurstExecutor.sol";

// 模拟 WETH 合约
contract MockWETH {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    event Deposit(address indexed dst, uint256 wad);
    event Approval(address indexed src, address indexed guy, uint256 wad);
    event Transfer(address indexed src, address indexed dst, uint256 wad);
    
    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }
    
    function approve(address guy, uint256 wad) external returns (bool) {
        allowance[msg.sender][guy] = wad;
        emit Approval(msg.sender, guy, wad);
        return true;
    }
    
    function transfer(address dst, uint256 wad) external returns (bool) {
        require(balanceOf[msg.sender] >= wad, "Insufficient balance");
        balanceOf[msg.sender] -= wad;
        balanceOf[dst] += wad;
        emit Transfer(msg.sender, dst, wad);
        return true;
    }
    
    function transferFrom(address src, address dst, uint256 wad) external returns (bool) {
        require(balanceOf[src] >= wad, "Insufficient balance");
        require(allowance[src][msg.sender] >= wad, "Insufficient allowance");
        
        balanceOf[src] -= wad;
        balanceOf[dst] += wad;
        allowance[src][msg.sender] -= wad;
        
        emit Transfer(src, dst, wad);
        return true;
    }
}

// 模拟 Aave Pool 合约
contract MockAavePool {
    mapping(address => mapping(address => uint256)) public balances;
    MockWETH public weth;
    
    event Supply(address indexed asset, uint256 amount, address indexed onBehalfOf, uint16 referralCode);
    
    constructor(address _weth) {
        weth = MockWETH(_weth);
    }
    
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external {
        require(asset == address(weth), "Only WETH supported");
        require(weth.balanceOf(msg.sender) >= amount, "Insufficient WETH balance");
        
        // 转移 WETH 到池子 (使用 transferFrom，因为调用者是 BurstExecutor)
        weth.transferFrom(msg.sender, address(this), amount);
        
        // 记录用户余额（简化的 aToken 逻辑）
        balances[asset][onBehalfOf] += amount;
        
        emit Supply(asset, amount, onBehalfOf, referralCode);
    }
    
    function getBalance(address asset, address user) external view returns (uint256) {
        return balances[asset][user];
    }
}

// 故意失败的合约
contract FailingContract {
    function failWithReason() external pure {
        revert("Intentional failure");
    }
    
    function failWithoutReason() external pure {
        revert();
    }
}

contract BurstExecutorTest is Test {
    BurstExecutor public burstExecutor;
    MockWETH public weth;
    MockAavePool public aavePool;
    FailingContract public failingContract;
    
    address public user = address(0x1);
    uint256 public constant TEST_AMOUNT = 1 ether;
    
    function setUp() public {
        // 部署合约
        burstExecutor = new BurstExecutor();
        weth = new MockWETH();
        aavePool = new MockAavePool(address(weth));
        failingContract = new FailingContract();
        
        // 给测试用户一些 ETH
        vm.deal(user, 10 ether);
    }
    
    function testSuccessfulExecution() public {
        vm.startPrank(user);
        
        // 准备操作：ETH -> WETH -> Approve -> Aave Supply
        BurstExecutor.Action[] memory actions = new BurstExecutor.Action[](3);
        
        // 1. 存入 WETH
        actions[0] = BurstExecutor.Action({
            target: address(weth),
            data: abi.encodeWithSignature("deposit()"),
            value: TEST_AMOUNT
        });
        
        // 2. 批准 Aave 使用 WETH
        actions[1] = BurstExecutor.Action({
            target: address(weth),
            data: abi.encodeWithSignature("approve(address,uint256)", address(aavePool), TEST_AMOUNT),
            value: 0
        });
        
        // 3. 存入 Aave
        actions[2] = BurstExecutor.Action({
            target: address(aavePool),
            data: abi.encodeWithSignature("supply(address,uint256,address,uint16)", address(weth), TEST_AMOUNT, user, 0),
            value: 0
        });
        
        // 执行操作
        bytes[] memory results = burstExecutor.execute{value: TEST_AMOUNT}(actions);
        
        // 验证结果
        assertEq(results.length, 3, "Should return 3 results");
        assertEq(weth.balanceOf(user), 0, "User WETH balance should be 0");
        assertEq(aavePool.getBalance(address(weth), user), TEST_AMOUNT, "User should have aWETH balance");
        
        vm.stopPrank();
    }
    
    function testInsufficientValue() public {
        vm.startPrank(user);
        
        BurstExecutor.Action[] memory actions = new BurstExecutor.Action[](1);
        actions[0] = BurstExecutor.Action({
            target: address(weth),
            data: abi.encodeWithSignature("deposit()"),
            value: TEST_AMOUNT
        });
        
        // 尝试用不足的 ETH 执行
        vm.expectRevert(abi.encodeWithSelector(BurstExecutor.InsufficientValue.selector, TEST_AMOUNT, TEST_AMOUNT / 2));
        burstExecutor.execute{value: TEST_AMOUNT / 2}(actions);
        
        vm.stopPrank();
    }
    
    function testActionFailure() public {
        vm.startPrank(user);
        
        BurstExecutor.Action[] memory actions = new BurstExecutor.Action[](2);
        
        // 第一个操作成功
        actions[0] = BurstExecutor.Action({
            target: address(weth),
            data: abi.encodeWithSignature("deposit()"),
            value: TEST_AMOUNT
        });
        
        // 第二个操作失败
        actions[1] = BurstExecutor.Action({
            target: address(failingContract),
            data: abi.encodeWithSignature("failWithReason()"),
            value: 0
        });
        
        // 应该回滚整个交易
        vm.expectRevert(abi.encodeWithSelector(BurstExecutor.ActionFailed.selector, 1, abi.encodeWithSignature("Error(string)", "Intentional failure")));
        burstExecutor.execute{value: TEST_AMOUNT}(actions);
        
        // 验证状态没有改变
        assertEq(weth.balanceOf(user), 0, "WETH balance should remain 0 after revert");
        
        vm.stopPrank();
    }
    
    function testEmptyActions() public {
        vm.startPrank(user);
        
        BurstExecutor.Action[] memory actions = new BurstExecutor.Action[](0);
        
        vm.expectRevert("No actions provided");
        burstExecutor.execute{value: 0}(actions);
        
        vm.stopPrank();
    }
    
    function testDustReturn() public {
        vm.startPrank(user);
        
        BurstExecutor.Action[] memory actions = new BurstExecutor.Action[](1);
        actions[0] = BurstExecutor.Action({
            target: address(weth),
            data: abi.encodeWithSignature("deposit()"),
            value: TEST_AMOUNT
        });
        
        uint256 initialBalance = user.balance;
        uint256 extraAmount = 0.1 ether;
        
        // 发送比需要更多的 ETH
        burstExecutor.execute{value: TEST_AMOUNT + extraAmount}(actions);
        
        // 验证多余的 ETH 被返还
        assertEq(user.balance, initialBalance - TEST_AMOUNT, "Extra ETH should be returned");
        
        vm.stopPrank();
    }
    
    function testEvents() public {
        vm.startPrank(user);
        
        BurstExecutor.Action[] memory actions = new BurstExecutor.Action[](1);
        actions[0] = BurstExecutor.Action({
            target: address(weth),
            data: abi.encodeWithSignature("deposit()"),
            value: TEST_AMOUNT
        });
        
        // 期望事件被触发
        vm.expectEmit(true, true, false, true);
        emit BurstExecutor.ActionExecuted(0, address(weth), abi.encodeWithSignature("deposit()"), TEST_AMOUNT, "");
        
        vm.expectEmit(true, false, false, true);
        emit BurstExecutor.Executed(user, 1, TEST_AMOUNT);
        
        burstExecutor.execute{value: TEST_AMOUNT}(actions);
        
        vm.stopPrank();
    }
    
    function testReceiveETH() public {
        // 测试合约可以接收 ETH
        payable(address(burstExecutor)).transfer(1 ether);
        assertEq(address(burstExecutor).balance, 1 ether);
    }
}
