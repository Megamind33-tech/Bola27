#!/bin/bash
# native/build.sh : builds the bones' code for this computer and for the phone (64-bit ARM). Needs clang and lld only: the phone brings its own libc and libm, of which stand-ins with nothing but the names are made here to link against.
cd "$(dirname "$0")"; W=${WORK:-/tmp/bola27}; T=$(mktemp -d); set -e; mkdir -p bin
[ -f gdextension_interface.h ] || (cd "$T" && "$W/godot" --headless --dump-gdextension-interface >/dev/null && cp gdextension_interface.h "$OLDPWD")
F="-std=c++17 -O3 -fPIC -shared -fvisibility=hidden -fno-exceptions -fno-rtti -fno-threadsafe-statics -ffp-contract=off -fno-math-errno -fno-builtin-sin -fno-builtin-cos -fno-builtin-sinf -fno-builtin-cosf -Wall -Wno-unused"
clang++ $F body.cpp -o bin/body.linux.x86_64.so -lm &
printf 'void sin(){}void cos(){}void acos(){}void asin(){}void atan2(){}void exp(){}void log(){}void pow(){}void tanh(){}void fmod(){}void sinf(){}void cosf(){}void acosf(){}void atan2f(){}' >"$T/m.c"; printf 'void memset(){}void memcpy(){}void memcmp(){}' >"$T/c.c"
mkdir "$T/inc"; echo "#include <stddef.h>" >"$T/inc/cstddef"; for b in 8 16 32 64; do echo "typedef __INT${b}_TYPE__ int${b}_t; typedef __UINT${b}_TYPE__ uint${b}_t;"; done >"$T/inc/cstdint"
A="--target=aarch64-linux-android24 -nostdlib -I$T/inc -fuse-ld=lld"; for l in m c; do clang $A -w -fno-builtin -shared -Wl,-soname,lib$l.so "$T/$l.c" -o "$T/lib$l.so"; done
clang++ $F $A -mno-outline-atomics -Wl,-z,max-page-size=16384 -Wl,--no-undefined -Wl,-soname,libbody.android.arm64.so -Wl,--hash-style=both -s body.cpp -o bin/libbody.android.arm64.so -L"$T" -lm -lc
wait; ls -la bin; llvm-readelf -d bin/libbody.android.arm64.so | grep -E "NEEDED|TEXTREL" || true
