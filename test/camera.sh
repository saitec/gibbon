#!/bin/zsh
# Records with the real camera that is plugged in, then says what came out. Switches the camera on, so ask whoever is in the room.
#   zsh test/camera.sh [takes] [seconds]       The takes are deleted afterwards. KEEP=1 keeps them.
cd "$(dirname "$0")/.."; W=$(mktemp -d); A=build/debug/Gibbon.app
[[ -d $A ]] || { echo "Build it first: zsh build.sh debug"; exit 1 }
# Through "open", so macOS asks Gibbon's own permission and not the terminal's.
open -n -W --stdout $W/out --stderr $W/err $A --args --real-camera $W/takes ${1:-3} ${2:-3} ${@:3}
cat $W/out; grep -q FAIL $W/out || [[ ! -s $W/out ]]; bad=$?
[[ -n $KEEP ]] && echo $W || rm -rf $W
[[ $bad = 1 ]] && { echo "The camera works."; exit 0 } || { echo "The camera does not work."; exit 1 }
