# Woof! for KNULLI — Anbernic RG35XX-H

This fork targets the Anbernic RG35XX-H (Allwinner H700, Cortex-A53, ARM64) running KNULLI.

## Runtime
- Uses bmdhacks' SDL3-over-SDL2 compatibility shim (`libSDL3.so.0`).
- Launches with `SDL_VIDEODRIVER=sdl2`, allowing KNULLI's SDL2 stack to handle display, audio and input.
- Does not use the NextUI framebuffer backend or KMS/DRM.
- Keeps configuration and save data inside `DOOM.pak/config` and `DOOM.pak/saves`.

## Build
The GitHub Actions workflow `.github/workflows/RG35XXH.yml` builds an ARM64 package on an ARM64 Ubuntu runner. It pins bmdhacks SDL to commit `6057d79baf8321bf190479a699655f06cc2a962f` and builds Woof! 16.0.0 with Cortex-A53 tuning.

Run it from **Actions → RG35XX-H KNULLI Build → Run workflow**. The resulting `DOOM-RG35XXH-KNULLI` artifact contains `DOOM.pak`.

## Game data
Place legally obtained IWADs in `DOOM.pak/iwads/`; optional PWAD and DEH files go in `DOOM.pak/mods/`. Commercial IWADs are not included.

The intended package root on the device is `/userdata/ports/DOOM.pak`.
