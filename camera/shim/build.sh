#!/bin/bash
# Builds libcamshim.so (ours, committed next to this file). tools/camlib_fix.py installs it with the patched library.
set -e
cd "$(dirname "$0")"; mkdir -p out; CXX=${CXX:-clang++}
F="--target=aarch64-linux-android29 -fuse-ld=lld -O2 -fPIC -shared -nostdlib -fno-exceptions -fno-rtti -fno-asynchronous-unwind-tables -Wl,-z,max-page-size=16384 -Wl,--hash-style=both"
$CXX $F -DMEDIA -Wl,-soname,libmedia.so stubs.cpp -o out/libmedia.so
$CXX $F -Wl,-soname,libnativedisplay.so stubs.cpp -o out/libnativedisplay.so
$CXX $F -s -Wl,-soname,libcamshim.so -Wl,--no-undefined -Lout camshim.cpp -lmedia -lnativedisplay -o libcamshim.so
ls -l libcamshim.so
