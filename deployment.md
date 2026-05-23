# Deployment notes

## Preflight

Install solc 0.8.20 or newer and run `./compile.sh --out build`.

## Deploy sequence

1. Deploy `TreasuryBudget` from the admin account.
2. Create categories with `createCategory`.
3. Set amounts with `setBudget` or `setBudgets`.
4. Verify source and ABI against the build output.

## Event log

Watch `CategoryCreated`, `BudgetSet`, `Spent`, `BudgetReset`, and `AdminChanged`.

## Period semantics

`currentPeriod()` is `block.timestamp / 30 days`. Spent counters roll lazily on the next write.

## Operational checks

Reject zero categories, zero amounts, unknown categories, and overspends. The contract never holds ETH; spend calls are accounting entries.
