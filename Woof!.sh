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

# FluidSynth searches the Woof! preference directory's soundfonts/ folder.
# If the user supplied an SF2 in the port's sf2/ folder, stage the first
# alphabetically so it is automatically available as a FluidSynth device.
SOUNDFONT_DIR="$GAMEDIR/config/.config/woof/soundfonts"
mkdir -p "$SOUNDFONT_DIR"
SF2_FILE="$(find "$GAMEDIR/sf2" -maxdepth 1 -type f -iname '*.sf2' -print 2>/dev/null | LC_ALL=C sort -f | head -n 1)"
if [ -n "$SF2_FILE" ]; then
    SF2_NAME="$(basename "$SF2_FILE")"
    cp -f "$SF2_FILE" "$SOUNDFONT_DIR/$SF2_NAME"
    log "Found SF2 soundfont: $SF2_FILE"
    log "Staged FluidSynth soundfont: $SOUNDFONT_DIR/$SF2_NAME"
else
    log "No .sf2 soundfont found in $GAMEDIR/sf2; FluidSynth will use any other configured soundfont"
fi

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

# Find D4V files case-insensitively, whether placed directly in mods/
# or in a dedicated mods/D4V/ directory.
D4V_WAD="$(find "$GAMEDIR/mods" -maxdepth 2 -type f -iname 'D4V.wad' -print -quit)"
D4V_DEH="$(find "$GAMEDIR/mods" -maxdepth 2 -type f -iname 'D4V.deh' -print -quit)"

# Prefer Doom II, but allow Ultimate Doom (with some D4V features unavailable).
D4V_IWAD="$(find "$GAMEDIR/iwads" -maxdepth 1 -type f -iname 'DOOM2.WAD' -print -quit)"
if [ -z "$D4V_IWAD" ]; then
    D4V_IWAD="$(find "$GAMEDIR/iwads" -maxdepth 1 -type f -iname 'DOOM.WAD' -print -quit)"
fi

if [ -n "$D4V_IWAD" ] && [ -n "$D4V_WAD" ] && [ -n "$D4V_DEH" ]; then
    log "Launching D4V with IWAD: $D4V_IWAD"
    log "D4V PWAD: $D4V_WAD"
    log "D4V DeHackEd patch: $D4V_DEH"
    if [[ "$(basename "$D4V_IWAD" | tr '[:upper:]' '[:lower:]')" == "doom.wad" ]]; then
        log "NOTE: Ultimate Doom IWAD selected; some D4V features may be unavailable"
    fi
    "$GAMEDIR/woof" -iwad "$D4V_IWAD" -file "$D4V_WAD" -deh "$D4V_DEH"
else
    log "D4V launch conditions not met; launching Woof! with IWAD autodetection"
    log "Detected IWAD: ${D4V_IWAD:-none}"
    log "Detected D4V WAD: ${D4V_WAD:-none}"
    log "Detected D4V DEH: ${D4V_DEH:-none}"
    "$GAMEDIR/woof" "$@"
fi

GAME_STATUS=$?
log "Woof! process exited with status: $GAME_STATUS"
log "=== Woof! PortMaster exit ==="
pm_finish
exit "$GAME_STATUS"
