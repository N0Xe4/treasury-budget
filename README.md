# treasury-budget

Treasury budget accounting for category-based monthly spending. Each category carries a 30-day budget, and every spend updates the remaining amount while emitting an event for off-chain review.

## Quick start

```sh
git clone https://github.com/N0Xe4/treasury-budget.git
cd treasury-budget
./compile.sh --out build --optimize-runs 200
```

The helper writes `TreasuryBudget.abi` and `TreasuryBudget.bin` into the output directory.

## Compiler flags

| Flag | Default | Meaning |
| --- | --- | --- |
| `--out DIR` | `out` | artifact output directory |
| `--optimize-runs N` | `200` | optimizer run count passed to solc |
| `--no-optimize` | off | disable optimizer |
| `-h`, `--help` | off | print usage and exit |

## Environment

| Variable | Default | Meaning |
| --- | --- | --- |
| `SOLC` | `solc` | solc binary used for compilation |

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | compilation succeeded |
| `1` | solc missing or compilation failed |
| `2` | invalid command line usage |

## Sample input

```sh
SOLC=/usr/local/bin/solc ./compile.sh --out artifacts --no-optimize
```

Sample output:

```text
wrote artifacts to artifacts
```

## Contract calls

```text
createCategory(bytes32 category)
setBudget(bytes32 category, uint256 amount)
spend(bytes32 category, uint256 amount)
left(bytes32 category) -> uint256
```

`spend` and `setBudget` are admin-only. `left` reports the current period remainder; after a period boundary it reports the full configured amount until the next write rolls the category.

## Development and tests

Compile check:

```sh
./compile.sh --out build
```

There is no runtime test harness in the repository. Deployment checks and event expectations are documented in `deployment.md`; CI compiles every Solidity file with `solc --bin --abi`.
