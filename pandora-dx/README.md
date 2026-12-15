# Hypseus Singe 2.12.1 — Pandora's Box DX port (armhf / Cortex-A7 / Mali-400)

Keys: A,B,C = Button1-3, D,E,F = Skill1-3, 1 = Start1. (Joystick = arrows, coin = 5, quit = Esc.)
These are compiled in as defaults (-DPANDORA_DX=ON) AND provided in pandora-dx/hypinput.ini.

## What changed in the source
- src/CMakeLists.txt        : PANDORA_DX and TIME_BITS_64 options
- src/config.h.in           : PANDORA_DX define
- src/io/input.cpp          : default keymap A-F / 1 under #ifdef PANDORA_DX
- src/cmake/modules/BuildLibMPEG2.cmake : cross-compile fixes (CC, sysroot, quoted CFLAGS)
- src/cmake/toolchain-pandora-dx.cmake  : new, -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard
- pandora-dx/               : build-deps.sh, package.sh, launch.sh, hypinput.ini

## Before building: check the device (use your working Jazz2 binary)
    readelf -A jazz2 | grep -i "Tag_ABI_VFP_args\|Tag_FP_arch\|Tag_Advanced_SIMD"
    ldd --version          # on the device: glibc version
- VFP args present  -> hard-float (default).  Absent -> export PANDORA_FLOAT_ABI=softfp
- No NEON listed    -> export PANDORA_FPU=vfpv3-d16
- Build against the DEVICE's libraries (copy its rootfs, set PANDORA_SYSROOT). A PC-built
  binary linked against a newer glibc/SDL2 than the device has will not start.

## Missing libraries in your sysroot (ogg, vorbis, libzip)
Run pandora-dx/build-deps.sh (see header for usage); it installs static libs under <sysroot>/usr.

## Old SDL2 in the sysroot (e.g. Buildroot SDL2 2.0.5, SDL2_mixer 2.0.1)
src/sdl_compat.h shims the few newer APIs Hypseus uses (rumble, Vulkan flag, texture scale
mode) and src/game/singe/singeproxy.cpp tolerates SDL2_mixer without MP3/MIDI (warns instead of
aborting; a game fails only if it actually loads such a file). Verified: all 168 sources compile
against SDL2 2.0.5 / SDL2_ttf 2.0.14 / SDL2_mixer 2.0.1 / SDL2_image 2.0.1 headers and
against SDL2 2.30. Gamepad rumble is disabled on old SDL2. The SDL2 on the DEVICE must be at
least as new as the one you compiled against.

## Build
    PANDORA_SYSROOT=/path/to/device-rootfs ./pandora-dx/build-pandora-dx.sh --cross
    # or, on the device itself:  ./pandora-dx/build-pandora-dx.sh

## Package it
    CROSS=/opt/pandorydx/bin/arm-linux-gnueabihf- \
    SYSROOT=/opt/pandorydx/arm-buildroot-linux-gnueabihf/sysroot \
    ./pandora-dx/package.sh            # -> dist/hypseus-pandora-dx/ and .tar.gz
Copy the folder to the device, put games in singe/<game>/, run ./launch.sh <game>.

## Install layout on the device
    hypseus  fonts/ pics/ sound/ midi/  singe/<game>/...  pandora-dx/
    ./launch.sh dragons_lair

## Known risks (untested on hardware)
- Mali-400 = GLES 2.0 only; launcher forces SDL_RENDER_DRIVER=opengles2.
- Singe overlay textures are RGBA8888, which SDL's GLES2 renderer converts on the CPU each
  frame. If Singe games stutter but plain video is fine, this is the first suspect.
- Full-speed MPEG-2 decode on one A7 core is the other limit; try -sound_buffer 4096,
  and drop -linear_scale / scanlines / blend options.
