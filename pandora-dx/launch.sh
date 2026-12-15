#!/bin/bash
# Hypseus Singe launcher for Pandora's Box DX.
#   ./launch.sh                  list installed games
#   ./launch.sh <game> [opts]    run singe/<game>/ ; extra opts go to hypseus (e.g. -blend -linear_scale)
# Environment overrides:  WINDOWED=1  SOUND_BUFFER=4096  SDL_VIDEODRIVER=kmsdrm  DEBUGLOG=1
HERE="$(cd "$(dirname "$0")" && pwd)"

# Must run from the package folder: SDL_mixer's soundfont path (midi/soundfont.sf2) is relative.
cd "$HERE" || exit 1

# Bundled libraries (SDL2_ttf/mixer/image, vorbis, png, jpeg, libstdc++ ...) come first.
export LD_LIBRARY_PATH="$HERE/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Mali-400 is OpenGL ES 2.0 only: make SDL use its GLES2 renderer (never desktop GL).
export SDL_RENDER_DRIVER="${SDL_RENDER_DRIVER:-opengles2}"
# Only if SDL picks the wrong backend on your firmware (kmsdrm / x11 / fbdev / wayland):
#export SDL_VIDEODRIVER=kmsdrm
#export SDL_AUDIODRIVER=alsa

GAME="$1"
if [ -z "$GAME" ] || [ "${GAME:0:1}" = "-" ]; then
    echo "usage: $0 <game> [hypseus options]" >&2
    echo "Games found in $HERE/singe:" >&2
    for d in singe/*/; do
        g="$(basename "$d")"
        [ "$g" = "Framework" ] || [ "$g" = "actionmax" ] || echo "    $g" >&2
    done
    exit 1
fi
shift

# Script: zipped Singe game, else roms/<game>.zip, else unpacked .singe (same order as stock launcher)
SCRIPT_OPT="-zlua"; SCRIPT="singe/$GAME/$GAME.zip"
if [ ! -f "$SCRIPT" ]; then
    SCRIPT="roms/$GAME.zip"
    if [ ! -f "$SCRIPT" ]; then SCRIPT_OPT="-script"; SCRIPT="singe/$GAME/$GAME.singe"; fi
fi
FRAMEFILE="singe/$GAME/$GAME.txt"
[ -f "$FRAMEFILE" ] || FRAMEFILE="vldp/$GAME/$GAME.txt"

for f in "$SCRIPT" "$FRAMEFILE"; do
    [ -f "$f" ] || { echo "Missing: $HERE/$f" >&2; exit 1; }
done

OPTS=(-homedir "$HERE" -datadir "$HERE" -volume_nonvldp 5 -volume_vldp 20)
[ -n "$WINDOWED" ]     || OPTS+=(-fullscreen)
[ -z "$SOUND_BUFFER" ] || OPTS+=(-sound_buffer "$SOUND_BUFFER")

# Keymap: ./hypinput.ini is picked up automatically from -homedir (A-F buttons, 1 = start).
CMD=(./hypseus singe vldp -framefile "$FRAMEFILE" "$SCRIPT_OPT" "$SCRIPT" "${OPTS[@]}" "$@")

if [ -n "$DEBUGLOG" ]; then
    echo "${CMD[@]}" > hypseus.log; "${CMD[@]}" >> hypseus.log 2>&1
else
    "${CMD[@]}"
fi
rc=$?
[ $rc -eq 0 ] || echo "hypseus exited with code $rc (set DEBUGLOG=1 to write hypseus.log)" >&2
exit $rc
