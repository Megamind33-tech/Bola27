#!/bin/sh
# Builds the match engine for this computer and, when NDK is set, for Android, and puts it in the game.
# NDK=/path/to/android-ndk sh engine/build.sh [work folder]
set -e
cd "$(dirname "$0")"; W=${1:-/tmp/bola27_engine}; OUT=../game/native; mkdir -p $OUT
cmake -S . -B $W/pc >/dev/null
cmake --build $W/pc -j4
strip -o $OUT/pc.new $W/pc/libbola27_match.so; mv $OUT/pc.new $OUT/libbola27_match.linux.so # in one step: a running game may hold the old one
[ -n "$NDK" ] || exit 0
cmake -S . -B $W/phone -DCMAKE_TOOLCHAIN_FILE=$NDK/build/cmake/android.toolchain.cmake -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 -DANDROID_STL=c++_static >/dev/null
cmake --build $W/phone -j4 --target bola27_match
cp $W/phone/libbola27_match.so $OUT/libbola27_match.android.so; $NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip $OUT/libbola27_match.android.so
