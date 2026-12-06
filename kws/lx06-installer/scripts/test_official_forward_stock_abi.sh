#!/usr/bin/env bash
# Offline only. Supply a root with the target's glibc 2.25 and loader.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
root=${LX06_STOCK_ROOT:?set LX06_STOCK_ROOT to an independently identified stock-compatible root}
: "${TMPDIR:?set TMPDIR to an isolated POSIX filesystem}"
cc=${CC:-arm-linux-gnueabihf-gcc}
readelf=${READELF:-arm-linux-gnueabihf-readelf}
qemu=${QEMU_ARM:-qemu-arm}
lib="$root/lib/libc-2.25.so"
loader="$root/lib/ld-2.25.so"
[ -f "$lib" ] && [ -f "$loader" ] || { echo 'missing glibc 2.25 libc or loader' >&2; exit 1; }
[ "$(readlink -f "$root/lib/libc.so.6")" = "$(readlink -f "$lib")" ] &&
[ "$(readlink -f "$root/lib/ld-linux-armhf.so.3")" = "$(readlink -f "$loader")" ] || {
  echo 'runtime libc/loader symlinks do not resolve to the tested files' >&2; exit 1;
}
tmp=$(mktemp -d "$TMPDIR/of-abi-XXXXXX")
trap 'rm -rf "$tmp"' EXIT
flags=(-D_TIME_BITS=32 -D_FILE_OFFSET_BITS=32 -O2 -Wall -Wextra -Werror -fPIC)
"$cc" "${flags[@]}" -c "$repo/hooks/xiaoai/official-forward-store.c" -o "$tmp/store.o"
if "$cc" -D_TIME_BITS=64 -D_FILE_OFFSET_BITS=64 -c "$repo/hooks/xiaoai/official-forward-store.c" -o "$tmp/time64.o" 2>"$tmp/time64.err"; then
  echo 'time64 unexpectedly accepted' >&2; exit 1
fi
grep -q 'requires the stock ARM time32 stat64 ABI' "$tmp/time64.err" || { cat "$tmp/time64.err" >&2; exit 1; }
echo 'ARM time64 guard: PASS'
# No host libc in the link: every production undefined symbol must resolve in this libc.
"$cc" -shared -nostdlib -Wl,--no-undefined -o "$tmp/store.so" "$tmp/store.o" "$lib"
"$readelf" -h "$tmp/store.so" | grep -E 'Class:|Machine:|Flags:'
"$readelf" --dyn-syms -W "$tmp/store.so" | grep ' UND ' || true
if "$readelf" --dyn-syms -W "$tmp/store.so" | grep -Eq '@GLIBC_2\.(2[6-9]|[3-9][0-9])'; then echo 'unsupported glibc requirement' >&2; exit 1; fi
printf 'stock libc: '; sha256sum "$lib"
printf 'stock loader: '; sha256sum "$loader"
echo 'Stock link ABI: PASS'
crt=$($cc -print-sysroot)/usr/arm-linux-gnueabihf/lib
# Debian cross GCC commonly reports / as sysroot; allow other layouts explicitly.
crt=${ARM_CRT_DIR:-$crt}
gccdir=$(dirname "$("$cc" -print-file-name=crtbeginS.o)")
for test in test_official_forward_store test_official_forward_reservation test_official_forward_store_fork; do
  "$cc" "${flags[@]}" -Wno-unused-function -c "$repo/hooks/xiaoai/$test.c" -o "$tmp/$test.o"
  "$cc" -nostdlib -pie -Wl,--no-undefined -Wl,--dynamic-linker,/lib/ld-linux-armhf.so.3 \
    "$crt/Scrt1.o" "$crt/crti.o" "$gccdir/crtbeginS.o" "$tmp/$test.o" "$tmp/store.o" \
    "$lib" -lgcc "$gccdir/crtendS.o" "$crt/crtn.o" -o "$tmp/$test"
  if "$readelf" --dyn-syms -W "$tmp/$test" | grep -Eq '@GLIBC_2\.(2[6-9]|[3-9][0-9])'; then echo 'unsupported test ABI' >&2; exit 1; fi
  "$qemu" -L "$root" "$tmp/$test"
done
echo 'Stock QEMU fixtures: PASS'
