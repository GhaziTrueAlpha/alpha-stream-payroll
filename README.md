# StreamPayroll: per-second token payroll streams

> DAOs and remote teams still pay contributors in lumpy monthly transfers that either overpay early quits or trap liquidity. StreamPayroll lets an employer escrow tokens into a per-second salary stream where the employee withdraws accrued pay anytime and the employer can pause, resume, or cancel with exact settlement.

**Stack:** Solidity

**Status:** v0.18.0 development checkpoint (2026-12-04)

## Recent checkpoints
- v0.13.0 (2026-09-09): add Foundry-style harness with mock token and accrual withdrawal test
- v0.14.0 (2026-09-17): polish test pause freeze and resumed stream end extension math implementation notes in DEVLOG
- v0.15.0 (2026-10-03): test pause freeze and resumed stream end extension math
- v0.16.0 (2026-11-25): test cancel settlement, stranger rejection, and double withdrawal guard
- v0.17.0 (2026-11-28): polish freeze accrued view for cancelled streams and add closed-state regression test implementation notes...
- v0.18.0 (2026-12-04): prepare freeze accrued view for cancelled streams and add closed-state regression test implementation...

## Next milestone
- v1.0.0: freeze accrued view for cancelled streams and add closed-state regression test
