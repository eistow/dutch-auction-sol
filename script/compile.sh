#!/usr/bin/env sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OUT="$ROOT/build"

mkdir -p "$OUT"
solc --bin --abi "$ROOT/src/DutchAuction.sol" -o "$OUT" --overwrite

printf 'wrote %s\n' "$OUT"
