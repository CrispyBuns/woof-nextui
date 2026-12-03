#!/bin/bash
# PortMaster launcher for Woof! on KNULLI and other supported CFWs.

PORTDIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
GAMEDIR="$PORTDIR/woof-h700"
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
    controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
    controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
    controlfolder="$XDG_DATA_HOME/PortMaster"
else
    controlfolder="/roms/ports/PortMaster"
fi

if [ ! -f "$controlfolder/control.txt" ]; then
    echo "PortMaster control.txt not found: $controlfolder"
    exit 1
fi

source "$controlfolder/control.txt"
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

mkdir -p "$GAMEDIR/config/.config/woof" "$GAMEDIR/config/.local/share" \
    "$GAMEDIR/iwads" "$GAMEDIR/mods" "$GAMEDIR/saves"

if [ ! -f "$GAMEDIR/config/.config/woof/woof.cfg" ] && [ -f "$GAMEDIR/config/woof.cfg" ]; then
    cp "$GAMEDIR/config/woof.cfg" "$GAMEDIR/config/.config/woof/woof.cfg"
fi

# Keep Woof's settings and data inside the port's writable directory.
export HOME="$GAMEDIR/config"
export XDG_CONFIG_HOME="$GAMEDIR/config/.config"
export XDG_DATA_HOME="$GAMEDIR/config/.local/share"
export DOOMWADDIR="$GAMEDIR/iwads"
export DOOMWADPATH="$GAMEDIR/iwads:$GAMEDIR/mods:$GAMEDIR"

# Use the CFW-provided SDL2 stack through the bundled SDL3 compatibility shim.
export SDL_VIDEODRIVER=sdl2
export SDL_AUDIODRIVER=sdl2
export SDL_RENDER_DRIVER=software
export SDL_JOYSTICK_HIDAPI=0
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
export LD_LIBRARY_PATH="$GAMEDIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

mkdir -p "$GAMEDIR"
> "$GAMEDIR/log.txt"
exec >> "$GAMEDIR/log.txt" 2>&1

echo "=== Woof! PortMaster launch ==="
echo "CFW: ${CFW_NAME:-unknown}"
echo "Architecture: ${DEVICE_ARCH:-unknown}"

cd "$GAMEDIR" || {
    echo "Unable to enter game directory: $GAMEDIR"
    pm_finish
    exit 1
}

$ESUDO chmod +x "$GAMEDIR/woof"
if [ ! -x "$GAMEDIR/woof" ]; then
    echo "Woof! executable is missing: $GAMEDIR/woof"
    pm_finish
    exit 1
fi

# D4V is a Doom II mod: load its PWAD and DeHackEd patch together.
if [ -f "$GAMEDIR/iwads/DOOM2.WAD" ] && \
   [ -f "$GAMEDIR/mods/D4V/D4V.WAD" ] && \
   [ -f "$GAMEDIR/mods/D4V/D4V.DEH" ]; then
    echo "Loading Doom II with D4V.WAD and D4V.DEH"
    "$GAMEDIR/woof" -iwad "$GAMEDIR/iwads/DOOM2.WAD" \
        -file "$GAMEDIR/mods/D4V/D4V.WAD" \
        -deh "$GAMEDIR/mods/D4V/D4V.DEH"
else
    echo "Launching Woof! with IWAD autodetection"
    "$GAMEDIR/woof" "$@"
fi

GAME_STATUS=$?
pm_finish
exit "$GAME_STATUS"
