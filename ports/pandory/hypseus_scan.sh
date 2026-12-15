#!/bin/sh
# Make one launcher per game. Run it once from the front end after adding games (or after removing some), then restart the menu.
# Looks in pandory/hypseus/singe/* (Singe games) and pandory/hypseus/vldp/* (classic laserdisc games) and writes
# roms_pandory/scripts/<folder name in lower case>.sh (a copy of hypseus.sh, which takes its game from its own file name).
# It only ever writes files inside roms_pandory/scripts of the same card, and removes only launchers it made itself.
for DIR in /media/usb0 /media/sdcard /mnt/sdcard /media/mmcblk1p1; do
    [ -f "$DIR/pandory/hypseus/hypseus" ] && { CARD="$DIR"; break; }
done
[ -n "$CARD" ] || { echo "hypseus folder not found" >> /tmp/hypseus-early.log; exit 1; }
H="$CARD/pandory/hypseus"; S="$CARD/roms_pandory/scripts"; LOG="$H/hypseus-scan.log"
TEMPLATE="$H/hypseus.sh.template"
[ -f "$TEMPLATE" ] || { echo "no $TEMPLATE" > "$LOG"; exit 1; }
MARK="# made by hypseus_scan.sh"
: > "$LOG"
# remove what an earlier scan made (never a launcher that someone else wrote)
for F in "$S"/*.sh; do [ -f "$F" ] && grep -q "^$MARK\$" "$F" 2>/dev/null && rm -f "$F"; done
N=0
for KINDDIR in singe vldp; do
    for D in "$H/$KINDDIR"/*/; do
        [ -d "$D" ] || continue
        G=${D%/}; G=${G##*/}
        L=$(echo "$G" | tr 'A-Z ' 'a-z_')
        # a game needs its framefile (and for Singe, its script)
        ls "$D"*.txt >/dev/null 2>&1 || { echo "skipped $KINDDIR/$G: no framefile (.txt)" >> "$LOG"; continue; }
        if [ "$KINDDIR" = singe ]; then ls "$D"*.singe >/dev/null 2>&1 || { echo "skipped singe/$G: no .singe script" >> "$LOG"; continue; }; fi
        [ "$L" = hypseus ] && continue
        if [ -f "$S/$L.sh" ] && ! grep -q "^$MARK\$" "$S/$L.sh"; then echo "kept your own $L.sh" >> "$LOG"; continue; fi
        { sed -n 1p "$TEMPLATE"; echo "$MARK"; sed 1d "$TEMPLATE"; } > "$S/$L.sh"
        chmod 755 "$S/$L.sh"; echo "made $L.sh ($KINDDIR/$G)" >> "$LOG"; N=$((N+1))
    done
done
echo "$N launchers made" >> "$LOG"
