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

## Controls: player 1 only (same text as the device README)
| Key | What it does |
|---|---|
| arrows | move |
| `A` `B` `C` `D` `E` `F` | the six buttons: button 1-3, skill 1-3 (extra buttons in Singe games) |
| `A` | also the coin (`KEY_COIN1 = KEY_BUTTON1 = a`, as the published `daphne hypseus.zip`) |
| `1` | Start 1. It puts coin 1 in first, then Start: one press starts the game (`HYPSEUS_AUTOCOIN=0` in the launcher: Start only) |
| `2` | Start 2, with coin 2 first (as the published package) |
| `I` (KEY_PAUSE slot, also `P`) | tap = pause / resume, held 3 s = leave the game |
| `1` + `2` together | the same as `I`, for a cabinet with no Select |

Where it lives: `src/io/pandory_start.h` (pure, unit-tested state machine: 100 ms hold-back so the first key of the chord reaches nothing; a tap still
gives Start at least 260 ms; coin 160 ms, gap 120 ms), `pandory_start_key()` in `src/io/input.cpp`, and the hook in
`singe::process_keydown/keyup` (`src/game/singe.cpp`). **Singe games do not use `process_keydown` in `input.cpp`**: keys go to `singe::process_keydown`,
so the hook is there; in Singe's "full keyboard" mode (typing games) the hook is skipped. Unit test: `ports/pandory/tests/start_chord_test.cpp`
(`g++ -std=c++11 -Isrc/io ... && ./a.out` prints `start keys ok`; mutants must fail). The `pandory:` lines in the log show each key and what the game
was given (`HYPSEUS_KEYLOG=0` turns them off).

## Resolutions
640x480 is the device's own screen. Hypseus scales the video with the GPU; no change was made. 1280x720: not checked on a picture.
