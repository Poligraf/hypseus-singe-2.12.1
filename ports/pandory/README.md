# Hypseus Singe 2.12.1 on the Pandory DX: build notes

Branch `2.12.1-pandorydx` of `Poligraf/hypseus-singe-2.12.1` (fork of DirtBagXon/hypseus-singe, base tag `v2.12.1`).
First commit on the branch is the user's own port (`Apply user patch ...`); everything under `ports/pandory/` and the commits after it are ours.

## Build (PC, Manjaro/Arch; Linaro GCC 6.3.1, no GCC 13 needed)
Needs the toolchain checkout at `/opt/pandorydx` (or `--sdk`), plus `cmake make autoconf automake libtool pkgconf python curl unzip zip`
and the PC's libogg/libvorbis headers. `libmpeg2` is built from the bundled tarball with autotools inside the build.

    sh ports/pandory/build.sh --deps-zip "/path/to/daphne hypseus.zip"

* `--deps-zip` is the user's published Hypseus package (`Poligraf/pandorydx-binaries`, `daphne hypseus.zip`). Only its `libs/` are used:
  the ARM SDL2_mixer, SDL2_ttf, libpng16, libzip, libvorbis, libvorbisfile, libogg that the device does not have. `pandora-dx/make-deps.sh` turns them
  into a prefix (`$SDK/ports/.cache/hypseus-deps`, with pkg-config files and pinned headers) the first time.
* Result: `../dist/hypseus.zip` in the device layout (`hypseus/pandory/hypseus/...`, `hypseus/roms_pandory/scripts/hypseus_scan.sh`).
* The PC build files are untouched: everything is under `-DPANDORA_DX=ON`. The user's own `pandora-dx/build-pandora-dx.sh` (native build on a device rootfs) still works.

## How the games are started (the stock menu passes no arguments)
`ports/pandory/hypseus.sh` is ONE launcher: the game is its own file name (`asterix.sh` -> `singe/Asterix`, `aceeuro.sh` -> `vldp/aceeuro`).
`hypseus_scan.sh` writes a copy per game folder it finds (marked, so a later scan only removes its own). It runs from the menu once.

## Controls: player 1 only
`io/input.cpp` (`PANDORA_DX`) and `ports/pandory/hypinput.ini`: arrows, A-F = the six game buttons, `A` is also the coin (as in the published `daphne hypseus.zip`); `1` = Start, and it puts a coin in first (one press plays out
coin, then Start), `I` = Select (the KEY_PAUSE slot). Select, or Start 1 + Start 2 together: a tap = pause, held 3 s = leave the game.
`io/pandory_start.h` is a pure state machine (100 ms hold-back, coin 160 ms, gap 120 ms, Start at least 260 ms); unit test
`ports/pandory/tests/start_chord_test.cpp` (`g++ -std=c++11 -Isrc/io ... && ./a.out` prints `start keys ok`; mutants must fail).
`HYPSEUS_AUTOCOIN=0` in a launcher: Start is only Start. `HYPSEUS_KEYLOG=0` turns the `pandory:` key log off.

## Resolutions
640x480 is the device's own screen. Hypseus scales the video with the GPU; no change was made. 1280x720: not checked on a picture.
