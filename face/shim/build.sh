#!/bin/bash
# Builds the face shim (libsecfr_engine.so) that maps the A51 FaceEngine C++ API
# onto the A50 C engine (libsecfr_engin5.so). Needs clang-18 + lld.
set -e
cd "$(dirname "$0")"
T=--target=aarch64-linux-android29
mkdir -p stubs/out
for c in stubs/*.c; do
  n=$(basename "$c" .c)
  clang $T -shared -nostdlib -fuse-ld=lld -Wl,-soname,$n.so "$c" -o stubs/out/$n.so
done
clang++ $T -std=c++17 -O2 -fPIC -shared -nostdlib -fuse-ld=lld -fno-exceptions -fno-rtti \
  -fno-stack-protector -fno-use-cxa-atexit -ffreestanding \
  -Wl,-soname,libsecfr_engine.so -Wl,--no-undefined -Lstubs/out faceshim.cpp \
  -lsecfr_engin5 -llog -lutils -lc++ -lc -o libsecfr_engine.so
md5sum libsecfr_engine.so
