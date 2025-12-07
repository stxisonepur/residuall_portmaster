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
echo "=== Residual – Zulu aarch64 runtime + Westonpack ==="

export XDG_DATA_HOME="$CONFDIR"
export XDG_CONFIG_HOME="$CONFDIR"
export XDG_CACHE_HOME="$CONFDIR"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

######### Check jar #########
JAR="$GAMEDIR/gamedata/residual.jar"
if [ ! -f "$JAR" ]; then
  pm_message "residual.jar not found."
  sleep 5
  pm_finish
  exit 1
fi

######### gptokeyb #########
if [ -n "$GPTOKEYB" ]; then
  $GPTOKEYB "residual" -c "$GAMEDIR/Residual.gptk" &
fi

######### Optional ARM extra libs #########
# Ensure the libs folder exists
if [ ! -d "$GAMEDIR/tools/libs.aarch64" ]; then
    mkdir -p "$GAMEDIR/tools/libs.aarch64"
fi
export LD_LIBRARY_PATH="$GAMEDIR/tools/libs.aarch64:$LD_LIBRARY_PATH"

######### Java options #########
# 1. Memory limits
# 2. Tell steamworks4j to look in our local libs folder, NOT /tmp
JAVA_OPTS="-Xms256m -Xmx512m -Dcom.codedisaster.steamworks.SharedLibraryPath=$GAMEDIR/tools/libs.aarch64"

###########################################################
# Helper: pick runtime file
###########################################################
pick_runtime() {
  local base="$1"
  local outvar="$2"
  local cand1="$controlfolder/libs/${base}.squashfs"
  local cand2="$controlfolder/libs/${base}.aarch64.squashfs"
  if [ -f "$cand1" ]; then eval "$outvar=\"$cand1\""; elif [ -f "$cand2" ]; then eval "$outvar=\"$cand2\""; else eval "$outvar=\"\""; fi
}

###########################################################
# Mount Runtimes
###########################################################
weston_dir=/tmp/weston_residual
$ESUDO mkdir -p "${weston_dir}"
pick_runtime "weston_pkg_0.2" WESTON_SQUASH
$ESUDO mount "$WESTON_SQUASH" "${weston_dir}"

zulu_dir=/tmp/zulu17
$ESUDO mkdir -p "${zulu_dir}"
pick_runtime "zulu17.54.21-ca-jre17.0.13-linux" ZULU_SQUASH
$ESUDO mount "$ZULU_SQUASH" "${zulu_dir}"
JAVABIN="$zulu_dir/bin/java"

###########################################################
# Run Game
###########################################################
pm_platform_helper "residual_zulu_weston"

cd "$GAMEDIR/gamedata" || exit 1

# We pass LD_LIBRARY_PATH explicitly in the env
$ESUDO env WRAPPED_LIBRARY_PATH="$GAMEDIR/tools/libs.aarch64" \
  "$weston_dir/westonwrap.sh" headless noop kiosk crusty_glx_gl4es \
    "$JAVABIN" $JAVA_OPTS -jar "$JAR"

###########################################################
# Cleanup
###########################################################
"$weston_dir/westonwrap.sh" cleanup 2>/dev/null || true
if [[ "$PM_CAN_MOUNT" != "N" ]]; then
  $ESUDO umount "${weston_dir}" 2>/dev/null || true
  $ESUDO umount "${zulu_dir}" 2>/dev/null || true
fi
pm_finish
