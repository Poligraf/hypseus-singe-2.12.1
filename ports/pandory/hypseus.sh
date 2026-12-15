#!/bin/sh
# Hypseus Singe launcher for Pandory DX (plain /bin/sh, no bashisms).
# ONE launcher for every game. The game is the NAME OF THIS FILE:
#     roms_pandory/scripts/asterix.sh      -> starts the game in pandory/hypseus/singe/<asterix, any case>/
#     roms_pandory/scripts/aceeuro.sh      -> starts the game in pandory/hypseus/vldp/aceeuro/
# A folder under singe/ is a Singe game; a folder under vldp/ is a classic laserdisc game (the name is the Hypseus game id).
# To add a game: copy this file to roms_pandory/scripts/<folder name>.sh (or run hypseus_scan.sh once: it does that for every game).
# The stock launcher gives no arguments, so the file name is the only thing it can pass.

LC_ALL=C; export LC_ALL
SELF=${0##*/}; GAME=${SELF%.sh}
# first thing: a trace that survives even if everything after fails (the card may be read-only for /tmp lookups, so both)
echo "$(date): $0 started (sh=$(readlink /proc/$$/exe 2>/dev/null), uid=$(id -u 2>/dev/null))" >> /tmp/hypseus-early.log 2>/dev/null

# ---------------- locate the game folder ----------------
HYPSEUS_DIR_OK=0
if [ -n "$HYPSEUS_DIR" ] && [ -f "$HYPSEUS_DIR/hypseus" ]; then HYPSEUS_DIR_OK=1; fi
if [ "$HYPSEUS_DIR_OK" = 0 ]; then
    for DIR in /media/usb0/pandory/hypseus /media/sdcard/pandory/hypseus /mnt/sdcard/pandory/hypseus /media/mmcblk1p1/pandory/hypseus; do
        if [ -f "$DIR/hypseus" ]; then HYPSEUS_DIR="$DIR"; HYPSEUS_DIR_OK=1; break; fi
    done
fi
if [ "$HYPSEUS_DIR_OK" = 0 ]; then echo "$(date): hypseus folder not found" >> /tmp/hypseus-early.log; exit 1; fi
cd "$HYPSEUS_DIR" || exit 1
HYPSEUS="$HYPSEUS_DIR/hypseus"
LIBS="$HYPSEUS_DIR/libs"
LOG="$HYPSEUS_DIR/hypseus-launch.log"
# append (like the older launchers) so earlier runs stay readable; start afresh only when it gets big
[ "$(wc -c < "$LOG" 2>/dev/null || echo 0)" -gt 300000 ] && : > "$LOG"
echo "==== $(date): $SELF started" >> "$LOG"

# ---------------- which game ----------------
# match the file name against the folder names, ignoring case ("asterix.sh" finds "Asterix")
lower() { echo "$1" | tr 'A-Z' 'a-z'; }
WANT=$(lower "$GAME"); KIND=""; GAME_ID=""
for D in singe/*/; do
    [ -d "$D" ] || continue; N=${D%/}; N=${N#singe/}
    if [ "$(lower "$N")" = "$WANT" ]; then KIND=singe; GAME_ID="$N"; break; fi
done
if [ -z "$KIND" ]; then
    for D in vldp/*/; do
        [ -d "$D" ] || continue; N=${D%/}; N=${N#vldp/}
        if [ "$(lower "$N")" = "$WANT" ]; then KIND=vldp; GAME_ID="$N"; break; fi
    done
fi
if [ -z "$KIND" ]; then
    {
        echo "ERROR: no game folder for '$GAME' (this launcher is named $SELF)."
        echo "Singe games found: $(ls singe 2>/dev/null | tr '\n' ' ')"
        echo "Classic games found: $(ls vldp 2>/dev/null | tr '\n' ' ')"
        echo "Rename this file to a folder name above, or run hypseus_scan.sh."
    } >> "$LOG"
    exit 1
fi
SOUND_BUFFER="${SOUND_BUFFER:-4096}"   # samples at 44100 Hz; Hypseus caps it at 4096

if [ "$KIND" = singe ]; then
    GDIR="$HYPSEUS_DIR/singe/$GAME_ID"
    SINGE_SCRIPT="$GDIR/$GAME_ID.singe"; [ -f "$SINGE_SCRIPT" ] || SINGE_SCRIPT=$(ls "$GDIR"/*.singe 2>/dev/null | head -1)
    FRAMEFILE="$GDIR/$GAME_ID.txt";      [ -f "$FRAMEFILE" ]    || FRAMEFILE=$(ls "$GDIR"/*.txt 2>/dev/null | head -1)
else
    GDIR="$HYPSEUS_DIR/vldp/$GAME_ID"
    FRAMEFILE="$GDIR/$GAME_ID.txt";      [ -f "$FRAMEFILE" ]    || FRAMEFILE=$(ls "$GDIR"/*.txt 2>/dev/null | head -1)
    SINGE_SCRIPT=""
fi

# ---------------- sound: the stock card (playbook 6.3, 20.10) ----------------
[ -x /usr/bin/av_config_hp.sh ] && /usr/bin/av_config_hp.sh --set-playback internal >/dev/null 2>&1
amixer cset name='Playback Path' 'HP' >/dev/null 2>&1
AUDIODEV=internal; export AUDIODEV
HOLD=""; for P in $(fuser /dev/snd/pcmC*p 2>/dev/null); do case "$P" in *[!0-9]*) continue;; esac; HOLD="$HOLD $P($(cat /proc/$P/comm 2>/dev/null))"; done   # BusyBox fuser: no -v

# ---------------- clean up after ourselves ----------------
HYP_PID=""
cleanup() {
    trap '' EXIT INT TERM HUP
    if [ -n "$HYP_PID" ] && kill -0 "$HYP_PID" 2>/dev/null; then
        kill "$HYP_PID" 2>/dev/null; sleep 1; kill -9 "$HYP_PID" 2>/dev/null
    fi
    sync
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

# a hypseus left over from an earlier run holds the sound card and the screen: stop it (exact name only)
for P in $(pidof hypseus 2>/dev/null); do kill "$P" 2>/dev/null; done

for GOV in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do { echo performance > "$GOV"; } 2>/dev/null; done

{
    echo "========================================"
    echo "Hypseus starting: $(date)"
    echo "launcher: $SELF -> game '$GAME_ID' ($KIND)"
    echo "dir: $HYPSEUS_DIR   libs: $LIBS"
    echo "governor: $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)   stack: $(ulimit -s)   $(grep -E 'MemAvailable|MemFree' /proc/meminfo 2>/dev/null | head -1)"
    echo "audio: /tmp/alsa_device.cfg = $(cat /tmp/alsa_device.cfg 2>/dev/null), AUDIODEV=$AUDIODEV, card held by:${HOLD:- nobody}"
    echo "volume: mixer at $(amixer cget name='Master Playback Volume' 2>/dev/null | sed -n 's/.*: values=//p')"
    for F in "$HYPSEUS" "$SINGE_SCRIPT" "$FRAMEFILE" "$HYPSEUS_DIR/hypinput.ini" "$HYPSEUS_DIR/fonts/default.ttf" "$HYPSEUS_DIR/pics/annunon.png" "$HYPSEUS_DIR/sound/grumble.wav"; do
        [ -n "$F" ] || continue
        if [ -f "$F" ]; then echo "FOUND:   $F"; else echo "MISSING: $F"; fi
    done
    if [ "$KIND" = vldp ]; then
        if [ -f "$HYPSEUS_DIR/roms/$GAME_ID.zip" ]; then echo "FOUND:   roms/$GAME_ID.zip"; else echo "MISSING: roms/$GAME_ID.zip (classic games need their ROM set)"; fi
    fi
    echo "video files in the game folder: $(find "$GDIR" -iname '*.m2v' 2>/dev/null | wc -l) .m2v"
    echo "framefile (first lines):"; head -5 "$FRAMEFILE" 2>/dev/null
    echo "========================================"
} >> "$LOG" 2>&1

if [ ! -f "$FRAMEFILE" ] || { [ "$KIND" = singe ] && [ ! -f "$SINGE_SCRIPT" ]; }; then
    echo "ERROR: required game files are missing. See the list above." >> "$LOG"; exit 1
fi

# -homedir keeps logs/, ram/ and screenshots/ on the card; -keymapfile must be RELATIVE to -homedir.
# Run in the background and wait, so signals reach our trap. stdin is /dev/null so an SDL assertion prompt can never hang us.
# HYPSEUS_KEYLOG=1: the game logs the cabinet keys it gets (first 80 lines). HYPSEUS_AUTOCOIN=0: Start does not put a coin in first.
# export HYPSEUS_KEYLOG=0     # the key log is on by default
# export HYPSEUS_AUTOCOIN=0
# HYPSEUS_PANDORY_SCALE (integer | fit | stretch) is read by the game; unset = the game's own choice.
if [ "$KIND" = singe ]; then
    set -- singe vldp -script "$SINGE_SCRIPT"
else
    set -- "$GAME_ID" vldp
fi
LD_LIBRARY_PATH="$LIBS${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    "$HYPSEUS" "$@" \
    -homedir "$HYPSEUS_DIR" -datadir "$HYPSEUS_DIR" \
    -framefile "$FRAMEFILE" -keymapfile hypinput.ini \
    -sound_buffer "$SOUND_BUFFER" -fullscreen \
    >> "$LOG" 2>&1 < /dev/null &
HYP_PID=$!
wait "$HYP_PID"
EXIT_CODE=$?
echo "hypseus exit code: $EXIT_CODE (128 + n: killed by signal n), ended $(date)" >> "$LOG"
exit "$EXIT_CODE"
