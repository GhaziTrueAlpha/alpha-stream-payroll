// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract StreamPayroll {
    struct Stream {
        address employer;
        address employee;
        address token;
        uint64 start;
        uint64 end;
        uint64 duration;
        uint64 pausedAt;
        uint64 pausedTotal;
        uint128 deposit;
        uint128 withdrawn;
        bool paused;
        bool closed;
    }

    uint256 public nextStreamId = 1;
    mapping(uint256 => Stream) private _streams;
    uint256 private _lock = 1;

    event StreamCreated(uint256 indexed id, address indexed employer, address indexed employee, address token, uint256 deposit, uint64 start, uint64 end);
    event Withdrawn(uint256 indexed id, address indexed employee, uint256 amount);
    event Paused(uint256 indexed id, uint64 pausedAt);
    event Resumed(uint256 indexed id, uint64 newEnd);
    event Canceled(uint256 indexed id, uint256 paidToEmployee, uint256 refundedToEmployer);

    modifier nonReentrant() {
        require(_lock == 1, "REENTRANT");
        _lock = 2;
        _;
        _lock = 1;
    }

    function createStream(address token, address employee, uint256 deposit, uint64 start, uint64 end) external nonReentrant returns (uint256 id) {
        require(token != address(0) && employee != address(0), "ZERO_ADDRESS");
        require(deposit > 0 && deposit <= type(uint128).max, "BAD_DEPOSIT");
        require(end > start && start >= block.timestamp, "BAD_WINDOW");
        id = nextStreamId++;
        _streams[id] = Stream(msg.sender, employee, token, start, end, end - start, 0, 0, uint128(deposit), 0, false, false);
        emit StreamCreated(id, msg.sender, employee, token, deposit, start, end);
        _pull(token, msg.sender, deposit);
    }

    function accrued(uint256 id) public view returns (uint256) {
        return _accrued(_stream(id));
    }

    function withdrawable(uint256 id) public view returns (uint256) {
        Stream storage s = _stream(id);
        if (s.closed) return 0;
        return _accrued(s) - s.withdrawn;
    }

    function getStream(uint256 id) external view returns (Stream memory) {
        return _stream(id);
    }

    function withdraw(uint256 id) external nonReentrant {
        Stream storage s = _stream(id);
        require(s.employee == msg.sender, "NOT_EMPLOYEE");
        require(!s.closed, "CLOSED");
        uint256 due = _accrued(s) - s.withdrawn;
        require(due > 0, "NOTHING_DUE");
        s.withdrawn += uint128(due);
        emit Withdrawn(id, msg.sender, due);
        _push(s.token, msg.sender, due);
    }

    function pause(uint256 id) external {
        Stream storage s = _stream(id);
        require(s.employer == msg.sender, "NOT_EMPLOYER");
        require(!s.closed && !s.paused, "BAD_STATE");
        require(block.timestamp >= s.start && block.timestamp < s.end, "OUTSIDE_WINDOW");
        s.paused = true;
        s.pausedAt = uint64(block.timestamp);
        emit Paused(id, s.pausedAt);
    }

    function resume(uint256 id) external {
        Stream storage s = _stream(id);
        require(s.employer == msg.sender, "NOT_EMPLOYER");
        require(!s.closed && s.paused, "BAD_STATE");
        uint64 delta = uint64(block.timestamp) - s.pausedAt;
        s.pausedTotal += delta;
        s.end += delta;
        s.paused = false;
        emit Resumed(id, s.end);
    }

    function cancel(uint256 id) external nonReentrant {
        Stream storage s = _stream(id);
        require(s.employer == msg.sender, "NOT_EMPLOYER");
        require(!s.closed, "CLOSED");
        uint256 earned = _accrued(s);
        uint256 paid = earned - s.withdrawn;
        uint256 refund = uint256(s.deposit) - earned;
        s.closed = true;
        s.withdrawn = uint128(earned);
        emit Canceled(id, paid, refund);
        _push(s.token, s.employee, paid);
        _push(s.token, s.employer, refund);
    }

    function _stream(uint256 id) internal view returns (Stream storage) {
        require(_streams[id].employer != address(0), "NO_STREAM");
        return _streams[id];
    }

    function _accrued(Stream storage s) internal view returns (uint256) {
        if (s.closed) return s.withdrawn;
        uint256 t = block.timestamp;
        if (t > s.end) t = s.end;
        if (s.paused && t > s.pausedAt) t = s.pausedAt;
        if (t <= s.start) return 0;
        uint256 active = t - s.start - s.pausedTotal;
        return (uint256(s.deposit) * active) / s.duration;
    }

    function _pull(address token, address from, uint256 amount) internal {
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, from, address(this), amount));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "TRANSFER_FROM_FAILED");
    }

    function _push(address token, address to, uint256 amount) internal {
        if (amount == 0) return;
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0xa9059cbb, to, amount));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "TRANSFER_FAILED");
    }
}
