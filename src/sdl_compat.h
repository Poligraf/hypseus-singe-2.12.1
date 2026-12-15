// sdl_compat.h - build against older SDL2 / SDL2_mixer headers (e.g. Buildroot's SDL2 2.0.5).
// Every shim only applies when the headers are too old to have the feature.
#ifndef SDL_COMPAT_H
#define SDL_COMPAT_H

#include <SDL.h>

#if !SDL_VERSION_ATLEAST(2, 0, 6)
#define SDL_WINDOW_VULKAN 0                       // no Vulkan on old SDL (or Mali-400)
#endif

#if !SDL_VERSION_ATLEAST(2, 0, 9)
#define SDL_GameControllerRumble(c, lo, hi, ms) (-1)   // rumble unsupported
#endif

#if !SDL_VERSION_ATLEAST(2, 0, 18)
#define SDL_GameControllerHasRumble(c) (SDL_FALSE)
#endif

#if !SDL_VERSION_ATLEAST(2, 0, 12)
// Texture filtering then follows SDL_HINT_RENDER_SCALE_QUALITY, which is set before creation.
#define SDL_ScaleModeLinear 1
#define SDL_SetTextureScaleMode(tex, mode) (0)
#endif

#endif // SDL_COMPAT_H
