#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' "usage: ./compile.sh [--out DIR] [--optimize-runs N] [--no-optimize]"
}

out_dir="out"
optimize_runs="200"
optimize=1

while [ "$#" -gt 0 ]; do
  case "$1" in
    --out)
      if [ "$#" -lt 2 ]; then usage >&2; exit 2; fi
      out_dir="$2"
      shift 2
      ;;
    --optimize-runs)
      if [ "$#" -lt 2 ]; then usage >&2; exit 2; fi
      optimize_runs="$2"
      shift 2
      ;;
    --no-optimize)
      optimize=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done

solc_bin="${SOLC:-solc}"
if ! command -v "$solc_bin" >/dev/null 2>&1; then
  printf 'solc not found: %s\n' "$solc_bin" >&2
  exit 1
fi

mkdir -p "$out_dir"
args=(--bin --abi -o "$out_dir")
if [ "$optimize" -eq 1 ]; then
  args+=(--optimize --optimize-runs "$optimize_runs")
fi

"$solc_bin" "${args[@]}" TreasuryBudget.sol
printf 'wrote artifacts to %s\n' "$out_dir"
