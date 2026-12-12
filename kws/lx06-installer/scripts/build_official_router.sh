#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
OUT=${LX06_ROUTER_BUILD_DIR:-hooks/xiaoai/build}
mkdir -p "$OUT"
CC=${CC:-arm-linux-gnueabihf-gcc}
LIB=${LX06_SYSROOT_LIB:-devlib}
DL=libdl.so.2
[ -f "$LIB/$DL" ] || DL=libdl-2.25.so
[ -f "$LIB/libc.so.6" ] && [ -f "$LIB/$DL" ] || {
  echo 'LX06 stock libc and libdl are required to link official-play-gate' >&2
  exit 1
}
$CC -D_TIME_BITS=32 -D_FILE_OFFSET_BITS=32 -O2 -Wall -Wextra -static \
  -o "$OUT/official-router" hooks/xiaoai/official-router.c runtime/doubao/src/json.c \
  runtime/doubao/src/text_match.c runtime/common/control_asr.c hooks/robust/stat225_shim.c \
  "${LX06_OPUS_ARCHIVE:--lopus}" -lm -lpthread
$CC -D_TIME_BITS=32 -D_FILE_OFFSET_BITS=32 -O2 -Wall -Wextra -fPIC -shared -nostdlib \
  -Wl,-z,now -Wl,-z,relro -Wl,-z,defs -L"$LIB" -Wl,-rpath-link,"$LIB" \
  -o "$OUT/official-play-gate.so" hooks/xiaoai/official-play-gate.c \
  -l:libc.so.6 "-l:$DL"
arm-linux-gnueabihf-strip "$OUT/official-router" "$OUT/official-play-gate.so"
# A GLIBC_2.4 version tag alone is insufficient. On LX06 dlsym is provided
# by libdl, whereas host glibc can put the same versioned name in libc.
versions=$(LC_ALL=C arm-linux-gnueabihf-readelf --version-info "$OUT/official-play-gate.so")
printf '%s\n' "$versions" | awk '
/File:/ { in_libdl = $0 ~ /File: libdl[.]so[.]2 / }
in_libdl && /Name: GLIBC_2[.]4 / { found=1 }
END { exit !found }
' || { echo 'official-play-gate must use stock libdl symbol versions' >&2; exit 1; }
printf '%s\n' "$versions"
