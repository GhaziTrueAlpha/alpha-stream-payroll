# StreamPayroll: per-second token payroll streams

DAOs and remote teams still pay contributors in lumpy monthly transfers that either overpay early quits or trap liquidity. StreamPayroll lets an employer escrow tokens into a per-second salary stream where the employee withdraws accrued pay anytime and the employer can pause, resume, or cancel with exact settlement.

**Stack:** Solidity  
**Edition:** Public  
**Maintainer:** Alpha Insiders

## Features
- Per-second accrual with withdrawable and accrued views over any ERC-20 token
- Pause and resume that freeze accrual and shift the stream end by exactly the paused duration
- Employer cancellation that pays earned wages and refunds the unaccrued remainder atomically
- Reentrancy-guarded low-level token transfers compatible with non-standard ERC-20 return values

## Quick start
```bash
forge test --match-contract StreamPayrollTest; deploy StreamPayroll then approve the token and call createStream(token, employee, deposit, start, end)
```

## Project layout
- `CHANGELOG.md`
- `LICENSE`
- `README.md`
- `VERSION`
- `docs/DEVLOG.md`
- `src/StreamPayroll.sol`
- `test/StreamPayroll.t.sol`

## Versioning
This repository follows a versioned commit timeline: each commit in the history records a concrete milestone, starting from 0.1.0 up to v1.0.0. See `CHANGELOG.md` for the full release timeline.

## License
MIT © 2026 Alpha Insiders
