#!/bin/sh
# Woof! for KNULLI / RG35XX-H. SDL3 is provided by bmdhacks' SDL2 backend shim.
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
mkdir -p "$DIR/config" "$DIR/iwads" "$DIR/mods" "$DIR/saves" "$DIR/config/.config/woof"
if [ ! -f "$DIR/config/.config/woof/woof.cfg" ] && [ -f "$DIR/config/woof.cfg" ]; then
    cp "$DIR/config/woof.cfg" "$DIR/config/.config/woof/woof.cfg"
fi
export HOME="$DIR/config"
export XDG_CONFIG_HOME="$DIR/config/.config"
export XDG_DATA_HOME="$DIR/config/.local/share"
export DOOMWADDIR="$DIR/iwads"
export DOOMWADPATH="$DIR/iwads:$DIR/mods:$DIR"
export LD_LIBRARY_PATH="$DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export SDL_VIDEODRIVER=sdl2
export SDL_AUDIODRIVER=sdl2
export SDL_RENDER_DRIVER=software
export SDL_JOYSTICK_HIDAPI=0
exec >>"$DIR/log.txt" 2>&1
echo "=== Woof! RG35XX-H launch ==="
echo "WAD argument: ${1:-<none>}"
cd "$DIR" || exit 1

if [ -n "${1:-}" ]; then
    case "$1" in
        *.doom|*.sh) exec sh "$1" "$DIR/woof" ;;
        *) exec "$DIR/woof" -iwad "$1" ;;
    esac
else
    exec "$DIR/woof"
fi
