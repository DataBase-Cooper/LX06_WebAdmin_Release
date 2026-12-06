#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mode=${1:-host}
case "$mode" in host|arm|sanitize) ;; *) exit 2;; esac
out=${DC_PHONE_BUILD_DIR:-build/phone-$mode}
mkdir -p "$out/obj"
sources=(phone_worker.c phone.c ../protocol.c support/xiaozhi/ws_frame.c)
flags=(-std=c11 -O2 -g -Wall -Wextra -Werror -Wno-deprecated-declarations -Wno-misleading-indentation -D_POSIX_C_SOURCE=200809L)
linkflags=()
if [ "${DC_PHONE_CLOCK_FIXTURE:-0}" = 1 ]; then sources+=(tests/phone_clock_fixture.c);linkflags+=(-Wl,--wrap=clock_gettime);fi
if [ "$mode" != arm ]; then
 if [ "$mode" = sanitize ]; then flags+=(-O1 -fno-omit-frame-pointer -fsanitize=address,undefined); fi
 gcc "${flags[@]}" "${sources[@]}" "${linkflags[@]}" -o "$out/lx06-phone-worker" -lssl -lcrypto
else
 legacy=${LX06_LEGACY_LIB:-/mnt/c/root}
 crt=/usr/arm-linux-gnueabihf/lib
 gccdir=$(dirname "$(arm-linux-gnueabihf-gcc -print-file-name=crtbeginS.o)")
 sources+=(../../../hooks/webd/shim225.c)
 objects=();index=0
 for source in "${sources[@]}"; do
  object="$out/obj/$index.o";index=$((index+1))
  arm-linux-gnueabihf-gcc "${flags[@]}" -I/usr/include -D_TIME_BITS=32 -DXZ_OPENSSL_1_0_COMPAT -fPIE -c "$source" -o "$object"
  objects+=("$object")
 done
 arm-linux-gnueabihf-gcc -nostdlib -pie -Wl,--dynamic-linker,/lib/ld-linux-armhf.so.3 \
  -Wl,-z,relro,-z,now -Wl,--unresolved-symbols=ignore-in-shared-libs \
  "$crt/Scrt1.o" "$crt/crti.o" "$gccdir/crtbeginS.o" "${objects[@]}" \
  "$legacy/sysarm-libssl.so.1.0.0" "$legacy/sysarm-libcrypto.so.1.0.0" \
  "$legacy/sysarm-libm-2.25.so" "$legacy/sysarm-libdl.so.2" "$legacy/sysarm-libc-2.25.so" \
  "$legacy/sysarm-libgcc_s.so.1" -lgcc "$gccdir/crtendS.o" "$crt/crtn.o" "${linkflags[@]}" -o "$out/lx06-phone-worker"
 arm-linux-gnueabihf-strip "$out/lx06-phone-worker"
 if arm-linux-gnueabihf-readelf --dyn-syms -W "$out/lx06-phone-worker" | grep -Eq '@GLIBC_2\.(2[6-9]|[3-9][0-9])'; then exit 1; fi
fi
python3 - "$mode" "$out" "${sources[@]}" <<'PY'
import hashlib,json,sys
from pathlib import Path
mode,out,*sources=sys.argv[1:];out=Path(out)
sources+=['phone.h','../protocol.h','../types.h','../io/compat.h','support/xiaozhi/ws_frame.h','build_phone.sh']
digest=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
binary=out/'lx06-phone-worker'
(out/'source-reference.json').write_text(json.dumps(dict(schema=1,mode=mode,binary=dict(sha256=digest(binary),bytes=binary.stat().st_size),sources={p:digest(p) for p in sorted(sources)}),indent=2)+'\n')
PY
