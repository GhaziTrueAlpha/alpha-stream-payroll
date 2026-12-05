// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/StreamPayroll.sol";

interface Vm {
    function warp(uint256) external;
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
}

contract MockToken {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "BALANCE");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount && allowance[from][msg.sender] >= amount, "ALLOWANCE");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract StreamPayrollTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    StreamPayroll payroll;
    MockToken token;
    address constant EMPLOYER = address(0xBEEF);
    address constant EMPLOYEE = address(0xCAFE);

    function setUp() public {
        payroll = new StreamPayroll();
        token = new MockToken();
        token.mint(EMPLOYER, 1000000 ether);
        vm.startPrank(EMPLOYER);
        token.approve(address(payroll), type(uint256).max);
        vm.stopPrank();
    }

    function _open(uint64 start, uint64 end, uint256 deposit) internal returns (uint256 id) {
        vm.startPrank(EMPLOYER);
        id = payroll.createStream(address(token), EMPLOYEE, deposit, start, end);
        vm.stopPrank();
    }

    function _eq(uint256 a, uint256 b, string memory label) internal pure {
        require(a == b, label);
    }

    function testAccrualAndWithdraw() public {
        uint64 t0 = uint64(block.timestamp);
        uint256 id = _open(t0, t0 + 100, 1000 ether);
        vm.warp(t0 + 50);
        _eq(payroll.accrued(id), 500 ether, "half accrued");
        vm.prank(EMPLOYEE);
        payroll.withdraw(id);
        _eq(token.balanceOf(EMPLOYEE), 500 ether, "employee paid");
        _eq(payroll.withdrawable(id), 0, "nothing pending");
        vm.prank(EMPLOYEE);
        (bool second,) = address(payroll).call(abi.encodeWithSignature("withdraw(uint256)", id));
        require(!second, "double withdraw must revert");
    }

    function testPauseFreezesAccrualAndExtendsEnd() public {
        uint64 t0 = uint64(block.timestamp);
        uint256 id = _open(t0, t0 + 100, 1000 ether);
        vm.warp(t0 + 25);
        vm.prank(EMPLOYER);
        payroll.pause(id);
        vm.warp(t0 + 60);
        _eq(payroll.accrued(id), 250 ether, "frozen while paused");
        vm.prank(EMPLOYER);
        payroll.resume(id);
        vm.warp(t0 + 80);
        _eq(payroll.accrued(id), 450 ether, "accrual resumes after shift");
        vm.warp(t0 + 135);
        _eq(payroll.accrued(id), 1000 ether, "full deposit vested at extended end");
    }

    function testCancelSettlesEarnedAndRefundsRest() public {
        uint64 t0 = uint64(block.timestamp);
        uint256 id = _open(t0, t0 + 100, 1000 ether);
        vm.warp(t0 + 30);
        vm.prank(EMPLOYEE);
        payroll.withdraw(id);
        vm.prank(EMPLOYER);
        payroll.cancel(id);
        _eq(token.balanceOf(EMPLOYEE), 300 ether, "earned paid to employee");
        _eq(token.balanceOf(EMPLOYER), 999700 ether, "unearned refunded to employer");
        _eq(payroll.accrued(id), 300 ether, "closed accrual stays frozen");
        _eq(payroll.withdrawable(id), 0, "closed stream withdrawable is zero");
        vm.prank(EMPLOYEE);
        (bool afterCancel,) = address(payroll).call(abi.encodeWithSignature("withdraw(uint256)", id));
        require(!afterCancel, "withdraw after cancel must revert");
        vm.prank(EMPLOYER);
        (bool again,) = address(payroll).call(abi.encodeWithSignature("cancel(uint256)", id));
        require(!again, "double cancel must revert");
    }

    function testRejectsStrangerWithdraw() public {
        uint64 t0 = uint64(block.timestamp);
        uint256 id = _open(t0, t0 + 10, 10 ether);
        vm.warp(t0 + 5);
        vm.prank(address(0xBAD));
        (bool ok,) = address(payroll).call(abi.encodeWithSignature("withdraw(uint256)", id));
        require(!ok, "stranger must not withdraw");
        _eq(payroll.withdrawable(id), 5 ether, "owed amount untouched");
    }
}
