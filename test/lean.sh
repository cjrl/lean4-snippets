#!/bin/sh
# Compile test/expected/*.lean.  Usage: test/lean.sh LEAN [MATHLIB]
# An error fails; the warnings about `sorry' are what the snippets are for.
lean=$1 mathlib=$2 failed=0 count=0
dir=$(cd "$(dirname "$0")/expected" && pwd)
for file in "$dir"/*.lean; do
  if grep -q '^import Mathlib' "$file" && [ -z "$mathlib" ]; then
    echo "skipped $(basename "$file"): needs Mathlib"
    continue
  fi
  if [ -n "$mathlib" ]; then
    out=$(cd "$mathlib" && lake env lean "$file" 2>&1)
  else
    out=$($lean "$file" 2>&1)
  fi || { echo "FAILED $(basename "$file")"; echo "$out"; failed=1; }
  count=$((count + 1))
done
echo "$count files checked"
exit $failed
