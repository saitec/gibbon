#!/bin/zsh
# Makes dist/Gibbon.dmg, with the window you drag him out of. GIBBON_SIGN names a certificate to sign with.
# A paid Apple Developer ID is needed before other people can open it without a warning.
#   zsh package.sh         build the app, then the disk
#   zsh package.sh disk    only the disk, around the app in build/release
set -e; cd "$(dirname "$0")"; NAME=Gibbon
[[ $1 = disk ]] || zsh build.sh release
[[ -d build/release/$NAME.app ]] || { echo "There's no app in build/release yet. Run: zsh package.sh"; exit 1 }
[[ -e /Volumes/$NAME ]] && { echo "A disk called $NAME is already open. Eject it in Finder, then try again."; exit 1 }
D=build/dmg; T=build/$NAME-open.dmg; rm -rf $D $T dist/$NAME.dmg; mkdir -p $D/.background dist
cp -R build/release/$NAME.app $D/; ln -s /Applications $D/Applications
cp Looks/installer.tiff $D/.background/window.tiff; cp Looks/$NAME.icns $D/.VolumeIcon.icns
hdiutil create -quiet -volname $NAME -srcfolder $D -format UDRW -fs HFS+ $T
hdiutil attach -quiet -nobrowse -noautoopen $T
trap 'hdiutil detach -quiet /Volumes/$NAME 2>/dev/null || true' EXIT
swiftc -suppress-warnings tools/dmg.swift -o build/dmg-window && build/dmg-window /Volumes/$NAME
# This one flag tells Finder the disk has its own icon.
xattr -wx com.apple.FinderInfo 0000000000000000040000000000000000000000000000000000000000000000 /Volumes/$NAME
rm -rf /Volumes/$NAME/.fseventsd; sync
hdiutil detach -quiet /Volumes/$NAME; trap - EXIT
hdiutil convert -quiet $T -format ULMO -o dist/$NAME.dmg
rm -rf $D $T; ls -lh dist/$NAME.dmg
