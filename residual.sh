#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

######### Locate PortMaster control folder #########
if [ -d "/opt/system/Tools/PortMaster" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/mnt/mmc/MUOS/PortMaster"
fi

source "$controlfolder/control.txt"
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"

get_controls

######### Directories #########
GAMEDIR="/$directory/ports/residual"
CONFDIR="$GAMEDIR/savedata/Residual"

mkdir -p "$CONFDIR"
cd "$GAMEDIR" || exit 1

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1
echo "=== Residual – Box64 + Westonpack ==="

export XDG_DATA_HOME="$CONFDIR"
export XDG_CONFIG_HOME="$CONFDIR"
export XDG_CACHE_HOME="$CONFDIR"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

######### Check game data #########
if [ ! -f "$GAMEDIR/gamedata/residual" ]; then
  pm_message "residual launcher not found.\nCopy your GOG Residual Linux folder (residual, residual.jar, runtime/, app/) into ports/residual/gamedata/."
  sleep 5
  pm_finish
  exit 1
fi

GAME="./residual"

######### Box64 #########
BOX64_BIN="$GAMEDIR/box64/box64"
if [ ! -x "$BOX64_BIN" ]; then
  pm_message "Box64 binary missing.\nPlace your compiled box64 at ports/residual/box64/box64."
  sleep 5
  pm_finish
  exit 1
fi

export PATH="$GAMEDIR/box64:$PATH"
export LD_LIBRARY_PATH="$GAMEDIR/box64/lib:$GAMEDIR/tools/libs.aarch64:$LD_LIBRARY_PATH"

# Box64 tuning
export BOX64_DYNAREC_STRONGMEM=1
export BOX64_LOG=0

######### gptokeyb #########
if [ -n "$GPTOKEYB" ]; then
  # do NOT quote $GPTOKEYB so its built-in args (e.g. -1) are preserved
  $GPTOKEYB "residual" -c "$GAMEDIR/Residual.gptk" &
fi

######### Mount Weston runtime #########
weston_dir=/tmp/weston
$ESUDO mkdir -p "${weston_dir}"
weston_runtime="weston_pkg_0.2"

if [ ! -f "$controlfolder/libs/${weston_runtime}.squashfs" ]; then
  if [ ! -f "$controlfolder/harbourmaster" ]; then
    pm_message "This port requires the latest PortMaster to run, please go to https://portmaster.games/ for more info."
    sleep 5
    pm_finish
    exit 1
  fi
  $ESUDO "$controlfolder/harbourmaster" --quiet --no-check runtime_check "${weston_runtime}.squashfs"
fi

if [[ "$PM_CAN_MOUNT" != "N" ]]; then
  $ESUDO umount "${weston_dir}" 2>/dev/null || true
fi

$ESUDO mount "$controlfolder/libs/${weston_runtime}.squashfs" "${weston_dir}"

######### Run game via westonwrap.sh + Box64 #########
pm_platform_helper "residual_box64_weston"

cd "$GAMEDIR/gamedata" || exit 1

# x86_64 libs for Box64: GOG runtime + Westonpack amd64 libs + optional local
BOX64_LD="$GAMEDIR/gamedata/runtime/lib:/tmp/weston/lib_amd64:$GAMEDIR/box64/lib"

# Turn on Box64 logging while debugging
export BOX64_LOG=1

# Limit Java heap so it fits into Box64 address space
# If it still fails, shrink Xmx to 384m or 256m
export _JAVA_OPTIONS="-Xms16m -Xmx96m -XX:-UseCompressedOops"
export JAVA_TOOL_OPTIONS="-Xms16m -Xmx96m -XX:-UseCompressedOops"

$ESUDO env WRAPPED_LIBRARY_PATH="$GAMEDIR/tools/libs.aarch64" \
  BOX64_LD_LIBRARY_PATH="$BOX64_LD" \
  LIBGL_NOBANNER=1 \
  "$weston_dir/westonwrap.sh" headless noop kiosk crusty_glx_gl4es \
    "$BOX64_BIN" "$GAME"

# Cleanup Weston
"$weston_dir/westonwrap.sh" cleanup 2>/dev/null || true
if [[ "$PM_CAN_MOUNT" != "N" ]]; then
  $ESUDO umount "${weston_dir}" 2>/dev/null || true
fi

pm_finish
