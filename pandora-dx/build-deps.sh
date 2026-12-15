#!/bin/bash
# Cross-build libogg, libvorbis, libzip (and zlib if missing) as STATIC libs for Pandora DX
# and install them under  <DEST>/usr  so pkg-config + CMake find them like sysroot libs.
#
#   CC=/opt/pandorydx/bin/arm-linux-gnueabihf-gcc \
#   SYSROOT=/opt/pandorydx/arm-buildroot-linux-gnueabihf/sysroot \
#   ./pandora-dx/build-deps.sh
#
# DEST defaults to SYSROOT (needs write access; if it is read-only, copy it:
#   sudo cp -a $SYSROOT ~/pandora-sysroot   and use SYSROOT=~/pandora-sysroot everywhere).
# Without SYSROOT, DEST defaults to $HOME/pandora-deps.
set -e
: "${CC:?set CC to the cross gcc}"
DEST="${DEST:-${SYSROOT:-$HOME/pandora-deps}}"
PREFIX=/usr
FLAGS="-mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -O2"
W="$(mktemp -d)"; cd "$W"
mkdir -p "$DEST"

ROOTS="$DEST"; [ -n "$SYSROOT" ] && ROOTS="$SYSROOT;$DEST"
cat > tc.cmake <<TC
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_C_COMPILER $CC)
set(CMAKE_C_FLAGS_INIT "$FLAGS")
$( [ -n "$SYSROOT" ] && echo "set(CMAKE_SYSROOT $SYSROOT)" )
set(CMAKE_FIND_ROOT_PATH $ROOTS)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
TC

build() {  # name url srcdir extra-cmake-args...
    local name=$1 url=$2 src=$3; shift 3
    echo "== building $name =="
    curl -fsSL "$url" | tar xz
    cmake -S "$src" -B "b-$name" -DCMAKE_TOOLCHAIN_FILE="$PWD/tc.cmake" \
        -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_PREFIX_PATH=$PREFIX -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 "$@"   # CMake >= 4 rejects projects declaring < 3.5
    cmake --build "b-$name" -j"$(nproc)"
    DESTDIR="$DEST" cmake --install "b-$name"
}

if [ ! -f "${SYSROOT:-/nonexistent}/usr/include/zlib.h" ]; then
    build zlib https://codeload.github.com/madler/zlib/tar.gz/refs/tags/v1.3.1 zlib-1.3.1 \
        -DZLIB_BUILD_EXAMPLES=OFF
fi
build ogg    https://codeload.github.com/xiph/ogg/tar.gz/refs/tags/v1.3.5     ogg-1.3.5 \
    -DBUILD_TESTING=OFF -DINSTALL_DOCS=OFF
build vorbis https://codeload.github.com/xiph/vorbis/tar.gz/refs/tags/v1.3.7  vorbis-1.3.7 \
    -DBUILD_TESTING=OFF
build libzip https://codeload.github.com/nih-at/libzip/tar.gz/refs/tags/v1.10.1 libzip-1.10.1 \
    -DBUILD_TOOLS=OFF -DBUILD_REGRESS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_DOC=OFF \
    -DENABLE_BZIP2=OFF -DENABLE_LZMA=OFF -DENABLE_ZSTD=OFF -DENABLE_OPENSSL=OFF \
    -DENABLE_GNUTLS=OFF -DENABLE_MBEDTLS=OFF -DENABLE_COMMONCRYPTO=OFF

echo
echo "Installed under $DEST$PREFIX"
echo "Now use, when configuring Hypseus:"
echo "  export PKG_CONFIG_SYSROOT_DIR=$DEST"
echo "  export PKG_CONFIG_LIBDIR=$DEST/usr/lib/pkgconfig:$DEST/usr/share/pkgconfig:$DEST$PREFIX/lib/pkgconfig"
echo "  -DCMAKE_FIND_ROOT_PATH=\"$ROOTS\""
