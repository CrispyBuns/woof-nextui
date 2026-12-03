#!/bin/bash
# PortMaster launcher for Woof! on KNULLI and other supported CFWs.

PORTDIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
GAMEDIR="$PORTDIR/woof-h700"

# Start logging before PortMaster setup so early failures are captured too.
mkdir -p "$GAMEDIR"
LOGFILE="$GAMEDIR/log.txt"
: > "$LOGFILE"
exec >> "$LOGFILE" 2>&1

log() {
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo 'time-unavailable')" "$*"
}

log "=== Woof! PortMaster launch ==="
log "Port directory: $PORTDIR"
log "Game directory: $GAMEDIR"
log "User: $(id 2>&1)"
log "Kernel: $(uname -a 2>&1)"
log "CFW: ${CFW_NAME:-unknown}"
log "Architecture: ${DEVICE_ARCH:-unknown}"
log "Arguments: $*"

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

log "PortMaster control directory: $controlfolder"
if [ ! -f "$controlfolder/control.txt" ]; then
    log "ERROR: PortMaster control.txt not found"
    exit 1
fi

source "$controlfolder/control.txt"
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls
log "PortMaster controls initialized"

mkdir -p "$GAMEDIR/config/.config/woof" "$GAMEDIR/config/.local/share" \
    "$GAMEDIR/iwads" "$GAMEDIR/mods" "$GAMEDIR/saves"

if [ ! -f "$GAMEDIR/config/.config/woof/woof.cfg" ] && [ -f "$GAMEDIR/config/woof.cfg" ]; then
    cp "$GAMEDIR/config/woof.cfg" "$GAMEDIR/config/.config/woof/woof.cfg"
    log "Copied default Woof configuration"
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

cd "$GAMEDIR" || {
    log "ERROR: Unable to enter game directory"
    pm_finish
    exit 1
}

log "--- Runtime diagnostics ---"
log "Woof executable: $GAMEDIR/woof"
log "LD_LIBRARY_PATH: $LD_LIBRARY_PATH"
log "SDL_VIDEODRIVER: $SDL_VIDEODRIVER"
log "SDL_AUDIODRIVER: $SDL_AUDIODRIVER"
log "SDL_RENDER_DRIVER: $SDL_RENDER_DRIVER"
log "DOOMWADDIR: $DOOMWADDIR"
log "DOOMWADPATH: $DOOMWADPATH"
log "Game directory contents:"
ls -lah "$GAMEDIR" 2>&1
log "IWAD files:"
ls -lah "$GAMEDIR/iwads" 2>&1
log "Mod files (up to 3 levels):"
find "$GAMEDIR/mods" -maxdepth 3 -type f -print 2>&1
log "Shared-library dependencies:"
if [ -x "$GAMEDIR/woof" ]; then
    ldd "$GAMEDIR/woof" 2>&1
else
    log "ERROR: Woof! executable is missing"
    pm_finish
    exit 1
fi

$ESUDO chmod +x "$GAMEDIR/woof"
if [ ! -x "$GAMEDIR/woof" ]; then
    log "ERROR: Woof! executable is not runnable"
    pm_finish
    exit 1
fi

# D4V can also run with Ultimate Doom, although some features are unavailable.
# Prefer Doom II when both IWADs are installed; otherwise fall back to Ultimate Doom.
D4V_IWAD=""
if [ -f "$GAMEDIR/iwads/DOOM2.WAD" ]; then
    D4V_IWAD="$GAMEDIR/iwads/DOOM2.WAD"
elif [ -f "$GAMEDIR/iwads/DOOM.WAD" ]; then
    D4V_IWAD="$GAMEDIR/iwads/DOOM.WAD"
fi

if [ -n "$D4V_IWAD" ] && \
   [ -f "$GAMEDIR/mods/D4V/D4V.WAD" ] && \
   [ -f "$GAMEDIR/mods/D4V/D4V.DEH" ]; then
    log "Launching D4V with IWAD: $D4V_IWAD"
    if [ "$D4V_IWAD" = "$GAMEDIR/iwads/DOOM.WAD" ]; then
        log "NOTE: Ultimate Doom IWAD selected; some D4V features may be unavailable"
    fi
    "$GAMEDIR/woof" -iwad "$D4V_IWAD" \
        -file "$GAMEDIR/mods/D4V/D4V.WAD" \
        -deh "$GAMEDIR/mods/D4V/D4V.DEH"
else
    log "D4V files or supported IWAD not found; launching Woof! with IWAD autodetection"
    "$GAMEDIR/woof" "$@"
fi

GAME_STATUS=$?
log "Woof! process exited with status: $GAME_STATUS"
log "=== Woof! PortMaster exit ==="
pm_finish
exit "$GAME_STATUS"
