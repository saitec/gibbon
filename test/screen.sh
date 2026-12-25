#!/bin/zsh
# Really records the screen, a window and an area, moving and still: GIBBON_SIGN="Your Certificate" ./test/screen.sh [seconds]
# Needs the certificate the installed Gibbon has, and Gibbon switched on under Screen Recording. No camera, no microphone. Everything it records is deleted.
cd "$(dirname "$0")/.."; A=$PWD/build/debug/Gibbon.app
H=$(mktemp -d)/gibbon-home; mkdir -p $H/Library/{Preferences,"Application Support",Caches}; trap 'rm -rf ${H:h}' EXIT
open -n -W --env CFFIXED_USER_HOME=$H $A --args --real-screen $H/said.txt ${1:-3} -includeAppWindowsInCaptures YES
cat $H/said.txt; echo; ! grep -q FAIL $H/said.txt
