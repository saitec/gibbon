#!/bin/zsh
# More than 150 cases, away from everything of the person's: ./test/checks.sh [rounds] [group]
# Runs a copy of the app with a home folder and a name of its own, because macOS keeps settings by name, not by home folder.
# No camera, microphone, screen or internet is used. GIBBON is the app to test, the debug build by default.
cd "$(dirname "$0")/.."; APP=${GIBBON:-build/debug/Gibbon.app}
grep -q "longest the window stood still" $APP/Contents/MacOS/Gibbon || { echo "$APP has no cases in it. They're only in a debug build: zsh build.sh debug"; exit 1 }
D=$(mktemp -d); H=$D/gibbon-home; A=$D/Gibbon.app; ID=ai.sloosh.gibbon.check.$$; mkdir -p $H/Library/{Preferences,"Application Support",Caches}
trap 'defaults delete $ID >/dev/null 2>&1; rm -f ~/Library/Preferences/$ID.plist; rm -rf $D' EXIT
cp -Rc $APP $A; /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $ID" $A/Contents/Info.plist
codesign --force --sign "${GIBBON_SIGN:--}" --options runtime --entitlements App/Gibbon.entitlements $A 2>/dev/null || { echo "Couldn't sign the copy."; exit 1 }
CFFIXED_USER_HOME=$H $A/Contents/MacOS/Gibbon --check ${1:-1} $2
