#!/bin/sh
# Build the dependency prefix for the Pandory DX build of Hypseus (no compiling: the ARM libraries come from a published package).
#   sh pandora-dx/make-deps.sh <daphne-hypseus.zip> [--sdk /opt/pandorydx] [--out <prefix>]
# Libraries (ARM, run on the device): SDL2_mixer 2.0.1, SDL2_ttf, libzip 1.3.2, libogg, libvorbis, libvorbisfile, libpng16, taken from
# the libs/ folder of the user's published Hypseus package (Poligraf/pandorydx-binaries, "daphne hypseus.zip").
# Headers: pinned upstream tags (fetched with curl), SDL 2.0.7 + SDL_image from the toolchain cache, ogg/vorbis from the PC's
# development files (their ABI is stable). The device has SDL2, SDL2_image, zlib and freetype; those are linked from the toolchain checkout.
set -e
ZIP="$1"; [ -f "$ZIP" ] || { echo "usage: $0 <daphne hypseus.zip> [--sdk dir] [--out dir]" >&2; exit 2; }
shift
SDK=/opt/pandorydx; OUT=""
while [ $# -gt 0 ]; do case "$1" in --sdk) SDK="$2"; shift 2;; --out) OUT="$2"; shift 2;; *) echo "unknown option $1" >&2; exit 2;; esac; done
[ -n "$OUT" ] || OUT="$SDK/ports/.cache/hypseus-deps"
DEV="$SDK/libraries_from_pandoradx"
[ -f "$DEV/libSDL2-2.0.so.0" ] || { echo "no device libraries at $DEV" >&2; exit 1; }
[ -d "$SDK/ports/.cache/sdl207/include" ] || { echo "no SDL 2.0.7 headers in $SDK/ports/.cache/sdl207" >&2; exit 1; }
[ -f /usr/include/vorbis/codec.h ] && [ -f /usr/include/ogg/ogg.h ] || { echo "install libvorbis and libogg development files on this PC (headers only)" >&2; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT/lib/pkgconfig" "$OUT/include/SDL2"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
unzip -q -j "$ZIP" '*/libs/*' -d "$T"
for L in libSDL2_mixer-2.0.so.0 libSDL2_ttf-2.0.so.0 libzip.so.5 libogg.so.0 libvorbis.so.0 libvorbisfile.so.3 libpng16.so.16; do cp "$T/$L" "$OUT/lib/$L"; done
cd "$OUT/lib"
ln -s libSDL2_mixer-2.0.so.0 libSDL2_mixer.so; ln -s libSDL2_ttf-2.0.so.0 libSDL2_ttf.so; ln -s libzip.so.5 libzip.so
ln -s libogg.so.0 libogg.so; ln -s libvorbis.so.0 libvorbis.so; ln -s libvorbisfile.so.3 libvorbisfile.so
# the device's own libraries, by link (they are linked against, not shipped)
for P in libSDL2-2.0.so.0:libSDL2.so libSDL2_image-2.0.so.0:libSDL2_image.so libz.so.1:libz.so libfreetype.so.6:libfreetype.so; do
    ln -s "$DEV/${P%%:*}" "${P##*:}"
done
cd "$OUT/include"
cp -r "$SDK/ports/.cache/sdl207/include/." SDL2/
cp "$SDK/ports/.cache/sdlimg201/SDL_image.h" SDL2/
curl -sfL -o SDL2/SDL_mixer.h https://raw.githubusercontent.com/libsdl-org/SDL_mixer/release-2.0.1/SDL_mixer.h
curl -sfL -o SDL2/SDL_ttf.h   https://raw.githubusercontent.com/libsdl-org/SDL_ttf/release-2.0.14/SDL_ttf.h
curl -sfL -o zlib.h           https://raw.githubusercontent.com/madler/zlib/v1.2.11/zlib.h   # the device has zlib 1.2.11
curl -sfL -o zconf.h          https://raw.githubusercontent.com/madler/zlib/v1.2.11/zconf.h.in
curl -sfL -o zip.h            https://raw.githubusercontent.com/nih-at/libzip/rel-1-3-2/lib/zip.h
curl -sfL -o "$T/zc.in"       https://raw.githubusercontent.com/nih-at/libzip/rel-1-3-2/cmake-zipconf.h.in
python3 - "$T/zc.in" zipconf.h <<'PY'
import re, sys
s = open(sys.argv[1]).read()
vals = {'SHORT_LIBZIP': '2', 'INT_LIBZIP': '4', 'LONG_LIBZIP': '4', 'LONG_LONG_LIBZIP': '8'}   # 32-bit ARM Linux
have = ('INTTYPES_H', 'STDINT_H', 'SYS_TYPES_H', 'INT8_T', 'UINT8_T', 'INT16_T', 'UINT16_T', 'INT32_T', 'UINT32_T', 'INT64_T', 'UINT64_T', 'SSIZE_T')
def f(m):
    n = m.group(1)
    if n in vals: return '#define %s %s' % (n, vals[n])
    if n.startswith('HAVE_') and n[5:-7] in have: return '#define %s 1' % n
    return '/* #undef %s */' % n
s = re.sub(r'#cmakedefine (\w+)(?: \$\{\w+\})?', f, s)
assert '${' not in s
open(sys.argv[2], 'w').write(s)
PY
cp -r /usr/include/ogg /usr/include/vorbis .
for N in sdl2:SDL2:2.0.7:-lSDL2 SDL2_ttf:SDL2_ttf:2.0.14:-lSDL2_ttf SDL2_mixer:SDL2_mixer:2.0.1:-lSDL2_mixer libzip:libzip:1.3.2:-lzip vorbisfile:vorbisfile:1.3.7:-lvorbisfile vorbis:vorbis:1.3.7:-lvorbis ogg:ogg:1.3.5:-logg; do
    F=${N%%:*}; R=${N#*:}; NAME=${R%%:*}; R=${R#*:}; V=${R%%:*}; LIBF=${R#*:}
    cat > "$OUT/lib/pkgconfig/$F.pc" <<PC
prefix=$OUT
libdir=\${prefix}/lib
includedir=\${prefix}/include
Name: $NAME
Description: $NAME for the Pandory DX
Version: $V
Libs: -L\${libdir} $LIBF
Cflags: -I\${includedir}/SDL2 -I\${includedir}
PC
done
echo "dependency prefix ready: $OUT"
