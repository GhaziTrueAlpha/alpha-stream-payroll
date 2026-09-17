# StreamPayroll: per-second token payroll streams

> DAOs and remote teams still pay contributors in lumpy monthly transfers that either overpay early quits or trap liquidity. StreamPayroll lets an employer escrow tokens into a per-second salary stream where the employee withdraws accrued pay anytime and the employer can pause, resume, or cancel with exact settlement.

**Stack:** Solidity

**Status:** v0.14.0 development checkpoint (2026-09-17)

## Recent checkpoints
- v0.9.0 (2023-05-24): implement pause and resume that shift stream end and freeze accrual
- v0.10.0 (2024-10-15): emit lifecycle events and expose stream snapshots
- v0.11.0 (2024-11-05): refactor stream lookups and centralize accrual math with address guards
- v0.12.0 (2025-04-12): harden cancellation pause window and zero-transfer handling
- v0.13.0 (2026-09-09): add Foundry-style harness with mock token and accrual withdrawal test
- v0.14.0 (2026-09-17): polish test pause freeze and resumed stream end extension math implementation notes in DEVLOG

## Next milestone
- v0.15.0: test pause freeze and resumed stream end extension math
