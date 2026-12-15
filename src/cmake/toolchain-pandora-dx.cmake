# CMake toolchain: Pandora's Box DX (Allwinner-class Cortex-A7, Mali-400, Linux/SDL2)
#
#   export PANDORA_SYSROOT=/path/to/device/rootfs     (strongly recommended)
#   cmake -DCMAKE_TOOLCHAIN_FILE=cmake/toolchain-pandora-dx.cmake -DPANDORA_DX=ON ...
#
# Overrides (environment):
#   PANDORA_TRIPLE      default arm-linux-gnueabihf
#   PANDORA_FLOAT_ABI   hard (default) | softfp   -- must match the device userland
#   PANDORA_FPU         default neon-vfpv4        -- use neon-vfpv3 / vfpv3-d16 if illegal-instruction

set(CMAKE_SYSTEM_NAME      Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)

if(DEFINED ENV{PANDORA_TRIPLE})
    set(_triple "$ENV{PANDORA_TRIPLE}")
else()
    set(_triple arm-linux-gnueabihf)
endif()
if(DEFINED ENV{PANDORA_FLOAT_ABI})
    set(_abi "$ENV{PANDORA_FLOAT_ABI}")
else()
    set(_abi hard)
endif()
if(DEFINED ENV{PANDORA_FPU})
    set(_fpu "$ENV{PANDORA_FPU}")
else()
    set(_fpu neon-vfpv4)
endif()

set(CMAKE_C_COMPILER   ${_triple}-gcc)
set(CMAKE_CXX_COMPILER ${_triple}-g++)
set(CMAKE_STRIP        ${_triple}-strip)

set(_cpu "-mcpu=cortex-a7 -mfpu=${_fpu} -mfloat-abi=${_abi}")
set(CMAKE_C_FLAGS_INIT   "${_cpu}")
set(CMAKE_CXX_FLAGS_INIT "${_cpu}")

# Build libmpeg2's decode loops in ARM state (its hand-written motion-comp
# assembly is ARM-state regardless). Same CPU flags as the main build.
set(LIBMPEG2_EXTRA_CFLAGS "${_cpu} -marm" CACHE STRING "extra CFLAGS for libmpeg2")

if(DEFINED ENV{PANDORA_SYSROOT} AND NOT "$ENV{PANDORA_SYSROOT}" STREQUAL "")
    set(CMAKE_SYSROOT "$ENV{PANDORA_SYSROOT}")
    set(CMAKE_FIND_ROOT_PATH "$ENV{PANDORA_SYSROOT}")
    set(ENV{PKG_CONFIG_SYSROOT_DIR} "$ENV{PANDORA_SYSROOT}")
    set(ENV{PKG_CONFIG_LIBDIR}
        "$ENV{PANDORA_SYSROOT}/usr/lib/${_triple}/pkgconfig:$ENV{PANDORA_SYSROOT}/usr/lib/pkgconfig:$ENV{PANDORA_SYSROOT}/usr/share/pkgconfig")
endif()

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
