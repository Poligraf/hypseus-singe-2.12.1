#!/bin/bash
# Assemble a self-contained Pandora DX folder + tar.gz from the cross-built binary.
#
#   CROSS=/opt/pandorydx/bin/arm-linux-gnueabihf- \
#   SYSROOT=/opt/pandorydx/arm-buildroot-linux-gnueabihf/sysroot \
#   ./pandora-dx/package.sh [path/to/hypseus]        (default: src/build/hypseus)
#
# Optional:  BUNDLE_SDL2=1   also ship the sysroot's libSDL2 (default: use the device's own SDL2,
#                            which matches its video/GPU drivers)
#            OUT=dist        output directory
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="${1:-$ROOT/src/build/hypseus}"
CROSS="${CROSS:-arm-linux-gnueabihf-}"
: "${SYSROOT:?set SYSROOT to the toolchain sysroot}"
NAME=hypseus-pandora-dx
OUT="${OUT:-$ROOT/dist}"; D="$OUT/$NAME"

[ -f "$BIN" ] || { echo "Binary not found: $BIN"; exit 1; }
"${CROSS}readelf" -h "$BIN" | grep -q "Machine:.*ARM" || { echo "$BIN is not an ARM binary"; exit 1; }

rm -rf "$D"; mkdir -p "$D/lib" "$D/singe" "$D/roms"

# Never ship: C library / loader (must match the device) and GPU / driver / audio-server libs.
EXCLUDE='^(ld-linux.*|libc\.so\.6|libm\.so\.6|libdl\.so\.2|libpthread\.so\.0|librt\.so\.1|libutil\.so\.1|libresolv\.so\.2|libnsl\.so\.1|libanl\.so\.1|libEGL.*|libGLES.*|libGL\.so.*|libOpenGL.*|libmali.*|libgbm.*|libdrm.*|libasound.*|libpulse.*|libX.*|libxcb.*|libwayland.*|libudev.*|libdbus.*)$'
[ -n "$BUNDLE_SDL2" ] || EXCLUDE="${EXCLUDE%)\$}|libSDL2-2\.0\.so\.0)\$"

SEARCH=("$SYSROOT/lib" "$SYSROOT/usr/lib" "$SYSROOT/lib/arm-linux-gnueabihf" "$SYSROOT/usr/lib/arm-linux-gnueabihf")
needed() { "${CROSS}readelf" -d "$1" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p'; }
locate() {
    local d p
    for d in "${SEARCH[@]}"; do [ -e "$d/$1" ] && { echo "$d/$1"; return; }; done
    p="$("${CROSS}gcc" -print-file-name="$1" 2>/dev/null)"          # libstdc++, libgcc_s
    [ -e "$p" ] && [[ "$p" = /* ]] && echo "$p"
}

cp "$BIN" "$D/hypseus"; "${CROSS}strip" --strip-unneeded "$D/hypseus"

declare -A seen; queue=("$D/hypseus"); bundled=(); excluded=(); missing=()
while [ ${#queue[@]} -gt 0 ]; do
    cur="${queue[0]}"; queue=("${queue[@]:1}")
    for lib in $(needed "$cur"); do
        [ -n "${seen[$lib]}" ] && continue; seen[$lib]=1
        if [[ "$lib" =~ $EXCLUDE ]]; then excluded+=("$lib"); continue; fi
        src="$(locate "$lib")"
        if [ -z "$src" ]; then missing+=("$lib"); continue; fi
        cp -L "$src" "$D/lib/$lib"; "${CROSS}strip" --strip-unneeded "$D/lib/$lib" 2>/dev/null || true
        bundled+=("$lib"); queue+=("$D/lib/$lib")
    done
done

# Game data Hypseus reads at runtime (relative to the package folder)
for dir in fonts pics sound midi; do cp -r "$ROOT/$dir" "$D/$dir"; done
cp "$ROOT/pandora-dx/hypinput.ini" "$D/hypinput.ini"
cp "$ROOT/pandora-dx/launch.sh" "$D/launch.sh"; chmod +x "$D/launch.sh" "$D/hypseus"
cat > "$D/singe/README.txt" <<'TXT'
Put each game in its own folder:   singe/<game>/<game>.zip  (or <game>.singe)
                                   singe/<game>/<game>.txt  (frame file) + the video/audio files it lists
Some games also need singe/Framework/. Run with:  ./launch.sh <game>
TXT

# Minimum glibc / libstdc++ the device must provide
req() { for f in "$D/hypseus" "$D"/lib/*; do "${CROSS}objdump" -T "$f" 2>/dev/null; done \
        | grep -o "$1_[0-9.]*" | sort -Vu | tail -1; }

( cd "$OUT" && tar czf "$NAME.tar.gz" "$NAME" )
echo
echo "== Package: $D  ($(du -sh "$D" | cut -f1))   archive: $OUT/$NAME.tar.gz"
echo "== Bundled libs (${#bundled[@]}): ${bundled[*]}"
echo "== Must already exist on the device (${#excluded[@]}): ${excluded[*]}"
[ ${#missing[@]} -eq 0 ] || echo "!! NOT FOUND in sysroot (build will fail to start): ${missing[*]}"
echo "== Device needs at least:  $(req GLIBC)   $(req GLIBCXX)  (bundled libstdc++ covers GLIBCXX)"
