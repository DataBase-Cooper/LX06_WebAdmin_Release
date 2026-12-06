#!/bin/sh
# Fetch official libopus and build a static ARM library. The tarball stays in
# the build directory and is not committed. control_asr on device links the
# stock libopus.so.0.6.1 (OPUS_LIBRARY); that file is not in this repository.
set -eu
cd "$(dirname "$0")/.."
VER=1.5.2
SHA256=65c1d2f78b9f2fb20082c38cbe47c951ad5839345876e46941612ee87f9a7ce1
URL=https://ftp.osuosl.org/pub/xiph/releases/opus/opus-${VER}.tar.gz
PREFIX=${LX06_OPUS_PREFIX:-$(pwd)/hooks/xiaoai/build/opus-arm}
CACHE=${LX06_OPUS_CACHE:-$(pwd)/hooks/xiaoai/build/cache}
mkdir -p "$CACHE" "$(dirname "$PREFIX")"
TARBALL=$CACHE/opus-${VER}.tar.gz
if [ ! -f "$TARBALL" ]; then
  curl -fL --retry 3 -o "$TARBALL.partial" "$URL"
  mv "$TARBALL.partial" "$TARBALL"
fi
GOT=$(sha256sum "$TARBALL" | awk '{print $1}')
if [ "$GOT" != "$SHA256" ]; then
  echo "opus tarball sha256 mismatch: $GOT" >&2
  exit 1
fi
if [ -f "$PREFIX/lib/libopus.a" ] && [ -f "$PREFIX/include/opus/opus.h" ]; then
  echo "$PREFIX"
  exit 0
fi
SRC=$CACHE/opus-${VER}
rm -rf "$SRC"
tar -xzf "$TARBALL" -C "$CACHE"
cd "$SRC"
./configure --host=arm-linux-gnueabihf --prefix="$PREFIX" \
  --enable-static --disable-shared --disable-extra-programs --disable-doc \
  CC=arm-linux-gnueabihf-gcc >/dev/null
make -j"$(nproc)" >/dev/null
make install >/dev/null
echo "$PREFIX"
