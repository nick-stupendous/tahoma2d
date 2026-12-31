#!/usr/bin/env bash
set -euo pipefail

ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-/usr/lib/android-sdk/ndk/26.1.10909125}"
DEPS="$HOME/deps-android-arm64"

if [ -f "$DEPS/src-libpng/CMakeLists.txt" ] && [ ! -f "$DEPS/png/lib/libpng.a" ]; then
  python3 - << 'PY'
from pathlib import Path
cm = Path.home() / "deps-android-arm64/src-libpng/CMakeLists.txt"
txt = cm.read_text()
txt = txt.replace("get_target_property(PNG_LIB_NAME png_static LOCATION)", "set(PNG_LIB_NAME libpng.a)")
txt = txt.replace("get_target_property(PNG_LIB_NAME png_shared LOCATION)", "set(PNG_LIB_NAME libpng.so)")
cm.write_text(txt)
PY
  rm -rf "$DEPS/bld-libpng"
  cmake -S "$DEPS/src-libpng" -B "$DEPS/bld-libpng" -G Ninja \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=arm64-v8a \
    -DANDROID_PLATFORM=android-34 \
    -DANDROID_STL=c++_shared \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DCMAKE_INSTALL_PREFIX="$DEPS/png" \
    -DBUILD_SHARED_LIBS=OFF \
    -DPNG_SHARED=OFF -DPNG_STATIC=ON -DPNG_TESTS=OFF -DPNG_TOOLS=OFF -DPNG_ARM_NEON=on
  cmake --build "$DEPS/bld-libpng" -j2
  cmake --install "$DEPS/bld-libpng"
fi
