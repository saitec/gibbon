#!/bin/zsh
# Makes dist/Gibbon.dmg. GIBBON_SIGN names a certificate to sign with. A paid Apple Developer ID is needed before other people can open it without a warning.
set -e; cd "$(dirname "$0")"; NAME=Gibbon; zsh build.sh release
D=build/dmg; rm -rf $D dist/$NAME.dmg; mkdir -p $D dist
cp -R build/release/$NAME.app $D/; ln -s /Applications $D/Applications
hdiutil create -quiet -volname $NAME -srcfolder $D -format ULMO -fs HFS+ dist/$NAME.dmg
rm -rf $D; ls -lh dist/$NAME.dmg
