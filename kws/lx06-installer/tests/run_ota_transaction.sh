#!/bin/sh
# Offline only. All outputs must be in an explicitly supplied fresh scratch dir.
set -eu
ulimit -c 0
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OUT=${1:?usage: run_ota_transaction.sh FRESH_SCRATCH_OUTPUT [host|arm|all]}
MODE=${2:-all}
case "$MODE" in host|arm|all) ;; *) exit 2;; esac
mkdir "$OUT"
exec >"$OUT/results.log" 2>&1
set -x
mkdir -p "$OUT/source/hooks/upgrade" "$OUT/source/tests"
cp "$ROOT/hooks/upgrade/ota-transaction.h" "$ROOT/hooks/upgrade/ota-policy.h" "$OUT/source/hooks/upgrade/"
cp "$ROOT/tests/test_ota_transaction.c" "$ROOT/tests/test_online_upgrade_policy.c" \
    "$ROOT/tests/run_ota_transaction.sh" "$OUT/source/tests/"
ROOT="$OUT/source"
if [ "$MODE" = host ] || [ "$MODE" = all ]; then
    gcc -std=c99 -Wall -Wextra -Werror -pedantic -g -O1 \
        -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie \
        "$ROOT/tests/test_ota_transaction.c" -o "$OUT/transaction-host"
    ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 "$OUT/transaction-host"
    gcc -std=c99 -Wall -Wextra -Werror -pedantic -g -O1 \
        -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie \
        "$ROOT/tests/test_online_upgrade_policy.c" -o "$OUT/policy-host"
    ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 "$OUT/policy-host"
fi
if [ "$MODE" = arm ] || [ "$MODE" = all ]; then
    arm-linux-gnueabihf-gcc -std=c99 -Wall -Wextra -Werror -pedantic -O2 -static \
        "$ROOT/tests/test_ota_transaction.c" -o "$OUT/transaction-arm"
    qemu-arm "$OUT/transaction-arm"
    arm-linux-gnueabihf-gcc -std=c99 -Wall -Wextra -Werror -pedantic -O2 -static \
        "$ROOT/tests/test_online_upgrade_policy.c" -o "$OUT/policy-arm"
    qemu-arm "$OUT/policy-arm"
fi
sha256sum "$ROOT/hooks/upgrade/ota-transaction.h" "$ROOT/tests/test_ota_transaction.c" \
    "$ROOT/hooks/upgrade/ota-policy.h" "$ROOT/tests/run_ota_transaction.sh"
