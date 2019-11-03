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

    event StreamCreated(uint256 indexed id, address indexed employer, address indexed employee, address token, uint256 deposit, uint64 start, uint64 end);

    function createStream(address token, address employee, uint256 deposit, uint64 start, uint64 end) external returns (uint256 id) {
        require(deposit > 0 && deposit <= type(uint128).max, "BAD_DEPOSIT");
        require(end > start, "BAD_WINDOW");
        id = nextStreamId++;
        _streams[id] = Stream(msg.sender, employee, token, start, end, end - start, 0, 0, uint128(deposit), 0, false, false);
        emit StreamCreated(id, msg.sender, employee, token, deposit, start, end);
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, msg.sender, address(this), deposit));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "TRANSFER_FROM_FAILED");
    }
}
