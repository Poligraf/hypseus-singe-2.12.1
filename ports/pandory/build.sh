#!/bin/sh
# Build Hypseus Singe for the Pandory DX with the Linaro GCC 6.3.1 toolchain, and package it.
#   sh ports/pandory/build.sh --deps-zip "<daphne hypseus.zip>" [--sdk /opt/pandorydx] [--out <dir>] [--jobs N]
# --deps-zip: the user's published Hypseus package (it holds the ARM SDL2_mixer/ttf/libzip/vorbis libraries, 4.1 of the README).
# Result: <out>/hypseus.zip (device package), <out>/hypseus-pandory.patch is made separately by git (see README.md).
set -e
SDK=/opt/pandorydx; OUT=""; ZIP=""; JOBS=$(nproc 2>/dev/null || echo 4)
while [ $# -gt 0 ]; do case "$1" in
    --sdk) SDK="$2"; shift 2;; --out) OUT="$2"; shift 2;; --deps-zip) ZIP="$2"; shift 2;; --jobs) JOBS="$2"; shift 2;;
    *) echo "unknown option $1" >&2; exit 2;; esac; done
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/../.." && pwd)
[ -n "$OUT" ] || OUT="$ROOT/../dist"
[ -d "$SDK/existing_toolchain_gcc_6.3.1_linaro" ] || { echo "no toolchain at $SDK (set --sdk)" >&2; exit 1; }
T="$SDK/existing_toolchain_gcc_6.3.1_linaro/bin/arm-linux-gnueabihf"
DEPS="$SDK/ports/.cache/hypseus-deps"
if [ ! -f "$DEPS/lib/libSDL2_mixer.so" ]; then
    [ -f "$ZIP" ] || { echo "dependency prefix missing: pass --deps-zip <daphne hypseus.zip>" >&2; exit 2; }
    sh "$ROOT/pandora-dx/make-deps.sh" "$ZIP" --sdk "$SDK" --out "$DEPS"
fi
for t in cmake make autoconf automake libtoolize pkg-config; do command -v $t >/dev/null || { echo "install $t (libmpeg2 is built with autotools)" >&2; exit 1; }; done
B="$ROOT/../build"; rm -rf "$B"
CCACHE=""; command -v ccache >/dev/null && CCACHE="-DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache"
PANDORYDX_SDK="$SDK" PANDORYDX_DEPS="$DEPS" cmake -S "$ROOT/src" -B "$B" -G "Unix Makefiles" \
    -DCMAKE_TOOLCHAIN_FILE="$ROOT/src/cmake/toolchain-pandorydx-linaro.cmake" \
    -DPANDORA_DX=ON -DTIME_BITS_64=OFF -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 $CCACHE
cmake --build "$B" -j"$JOBS"

# ---- stage: <game>/pandory/hypseus/... and <game>/roms_pandory/scripts/... (playbook 13.1) ----
S=/tmp/pdx-stage-hypseus; rm -rf "$S"; G="$S/hypseus/pandory/hypseus"; mkdir -p "$G/libs" "$G/singe" "$G/vldp" "$G/roms" "$S/hypseus/roms_pandory/scripts"
cp "$B/hypseus" "$G/hypseus"; "$T-strip" "$G/hypseus"
for L in libSDL2_mixer-2.0.so.0 libSDL2_ttf-2.0.so.0 libzip.so.5 libpng16.so.16 libvorbis.so.0 libvorbisfile.so.3 libogg.so.0; do cp "$DEPS/lib/$L" "$G/libs/"; done
# the Pandora Box DX 1.1 (board K6216) has no SDL2_image
cp "$SDK/libraries_from_pandoradx/libSDL2_image-2.0.so.0.0.1" "$G/libs/libSDL2_image-2.0.so.0"; mkdir -p "$G/licenses"; cp "$HERE/licenses/SDL2_image.txt" "$G/licenses/"
cp -r "$ROOT/fonts" "$ROOT/pics" "$ROOT/sound" "$G/"; mkdir -p "$G/midi"; cp "$ROOT/midi/soundfont.sf2" "$ROOT/midi/COPYING.txt" "$ROOT/midi/SOUNDFONTS.txt" "$G/midi/"
cp "$HERE/hypinput.ini" "$HERE/BUTTONS.txt" "$G/"; cp "$HERE/device-README.txt" "$G/README.txt"; cp "$ROOT/LICENSE" "$G/LICENSE.txt"
cp "$HERE/hypseus.sh" "$G/hypseus.sh.template"; cp "$HERE/hypseus_scan.sh" "$S/hypseus/roms_pandory/scripts/hypseus_scan.sh"
echo "Put your Singe games in singe/<name>/ and your classic laserdisc games in vldp/<name>/ (see README.txt)." > "$G/singe/PUT_GAMES_HERE.txt"
cp "$G/singe/PUT_GAMES_HERE.txt" "$G/vldp/PUT_GAMES_HERE.txt"; : > "$G/roms/.romfiles"
chmod 755 "$G/hypseus" "$S/hypseus/roms_pandory/scripts/hypseus_scan.sh" "$G/hypseus.sh.template"
mkdir -p "$OUT"; rm -f "$OUT/hypseus.zip"; (cd "$S" && zip -r -X -q "$OUT/hypseus.zip" hypseus)
cp "$B/hypseus" "$OUT/hypseus.unstripped"
echo "package: $OUT/hypseus.zip"
