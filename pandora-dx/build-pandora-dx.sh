#!/bin/bash
# Build Hypseus Singe for Pandora's Box DX (armhf, Cortex-A7, SDL2, Mali-400).
#
# Native on the device (needs: cmake build-essential libtool autoconf automake
#   pkg-config libsdl2-dev libsdl2-ttf-dev libsdl2-mixer-dev libsdl2-image-dev
#   libvorbis-dev libogg-dev zlib1g-dev libzip-dev):
#       ./pandora-dx/build-pandora-dx.sh
#
# Cross-compile from a PC (needs gcc-arm-linux-gnueabihf g++-arm-linux-gnueabihf
#   plus a copy of the device's root filesystem WITH its -dev packages):
#       PANDORA_SYSROOT=/path/to/rootfs ./pandora-dx/build-pandora-dx.sh --cross
set -e
cd "$(dirname "$0")/.."
OUT=build-pandora-dx
ARGS=(-DCMAKE_BUILD_TYPE=Release -DPANDORA_DX=ON -DTIME_BITS_64=OFF -DCMAKE_POLICY_VERSION_MINIMUM=3.5)

if [ "$1" = "--cross" ]; then
    [ -n "$PANDORA_SYSROOT" ] || { echo "Set PANDORA_SYSROOT to the device rootfs"; exit 1; }
    ARGS+=(-DCMAKE_TOOLCHAIN_FILE="$PWD/src/cmake/toolchain-pandora-dx.cmake")
else
    ARGS+=(-DCMAKE_C_FLAGS="-mcpu=cortex-a7 -mfpu=neon-vfpv4" -DCMAKE_CXX_FLAGS="-mcpu=cortex-a7 -mfpu=neon-vfpv4")
fi

mkdir -p "$OUT" && cd "$OUT"
cmake ../src "${ARGS[@]}"
make -j"$(nproc)"
file hypseus 2>/dev/null || true
echo "Built: $PWD/hypseus"
