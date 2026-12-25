#!/bin/zsh
# Builds the app with Apple's Command Line Tools alone. ./build.sh [debug|release]
set -e; cd "$(dirname "$0")"
NAME=Gibbon ID=ai.sloosh.gibbon SCHEME=gibbon VERSION=$(<VERSION)
M=${1:-release}; B=build/$M; mkdir -p $B

# The 26 SDK on purpose: from 27 on, SwiftUI's @State is a macro that only a full Xcode can expand.
SDK=${SDKROOT:-$(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX26*.sdk(NOn) 2>/dev/null | head -1)}
[[ -d $SDK ]] || { echo "Gibbon needs the macOS 26 SDK. Install the Command Line Tools for Xcode 26, or set SDKROOT to one."; exit 1 }
FLAGS=(-sdk "$SDK" -swift-version 5 -target arm64-apple-macos26.4 -module-name $NAME -default-isolation MainActor -parse-as-library ${${WARN:+}:--suppress-warnings})
for f in MemberImportVisibility DisableOutwardActorInference InferSendableFromCaptures GlobalActorIsolatedTypesUsability InferIsolatedConformances NonisolatedNonsendingByDefault; do
  FLAGS+=(-enable-upcoming-feature $f)
done
[[ $M = debug ]] && FLAGS+=(-Onone -D DEBUG -g) || FLAGS+=(-O -wmo -gnone)
find App -name '*.swift' | sort > $B/files

# The part that draws films on the graphics chip is Rust. Without Rust the app still builds, and the page draws every film.
RUSTC=${RUSTC:-$(command -v rustc || ls -d ~/.cargo/bin/rustc(N) ~/Claude/rust-*/bin/rustc(N) 2>/dev/null | tail -1)}
if [[ -n $RUSTC ]]; then
  D=build/draw; mkdir -p $D
  if [[ ! -f $D/libgibbon_draw.a || -n $(find Draw Film/ground.js -newer $D/libgibbon_draw.a -type f -print -quit) ]]; then
    MACOSX_DEPLOYMENT_TARGET=26.4 $RUSTC --edition 2021 --crate-type staticlib -O -C codegen-units=1 -o $D/libgibbon_draw.a Draw/draw.rs
  fi
  FLAGS+=(-D CHIP -L $D -lgibbon_draw)
fi
if [[ $M = debug ]]; then
  # Debug remembers what it built, so a small change takes seconds and not minutes.
  mkdir -p $B/o
  { print '{'; print "\"\": {\"swift-dependencies\": \"$B/o/all.swiftdeps\", \"swiftmodule\": \"$B/o/all.swiftmodule\"}"
    while read -r f; do o=$B/o/${${f%.swift}//\//-}; print ",\"$f\": {\"object\": \"$o.o\", \"swift-dependencies\": \"$o.swiftdeps\"}"; done < $B/files
    print '}'; } > $B/map.json
  # Only pictures or scene files changed? Then there is nothing to compile, and the compiler stumbles when it is asked to do nothing.
  STAMP=$(print -r -- "$FLAGS" $(<$B/files) | shasum | cut -c1-40)
  # New Rust has to be linked in again, and Swift doesn't notice it by itself.
  [[ -n $RUSTC && build/draw/libgibbon_draw.a -nt $B/$NAME ]] && rm -f $B/$NAME $B/o/App-Cut-Chip.o
  if [[ ! -x $B/$NAME || $(cat $B/stamp 2>/dev/null) != $STAMP || -n $(find App build.sh -newer $B/$NAME \( -name '*.swift' -o -name build.sh \) -print -quit) ]]; then
  swiftc $FLAGS -incremental -enable-batch-mode -output-file-map $B/map.json -j 8 -emit-executable -o $B/$NAME @$B/files
  print -r -- $STAMP > $B/stamp
  fi
else
  swiftc $FLAGS -num-threads 10 -o $B/$NAME @$B/files
fi

A=$B/$NAME.app; R=$A/Contents/Resources; I=$A/Contents/Info.plist
rm -rf $A; mkdir -p $A/Contents/MacOS $R/{Film,Sound,Mascot,Previews,Styles}
cp $B/$NAME $A/Contents/MacOS/
[[ $M = release ]] && strip -rSTx $A/Contents/MacOS/$NAME
cp Film/*.{js,html,md,txt} $R/Film/
cp Sound/*.m4a $R/Sound/
cp -R Previews/* $R/Previews/
cp -R Styles/* $R/Styles/
cp Fonts/Outfit.ttf $R/
cp Mascot/app/* Mascot/reel.png $R/Mascot/; mkdir -p $R/Logos; cp Logos/*.svg $R/Logos/
cp Looks/MenuBarIcon*.png Looks/$NAME.icns LICENSE NOTICE.md LICENSE-Screendrop-CC0 $R/
cp -R App/InputSounds $R/
find App -name '*.metal' -exec cp {} $R/ \;

sed "s/\\\$(PRODUCT_BUNDLE_IDENTIFIER)/$ID/g; s/\\\$([A-Z_]*URL_SCHEME)/$SCHEME/g" App/Info.plist > $I
for kv in "CFBundleExecutable string $NAME" "CFBundleIdentifier string $ID" "CFBundleName string $NAME" "CFBundlePackageType string APPL" \
  "CFBundleShortVersionString string $VERSION" "CFBundleVersion string 1" "CFBundleIconFile string $NAME" "LSMinimumSystemVersion string 26.4" \
  "LSUIElement bool true" "NSHighResolutionCapable bool true" "LSApplicationCategoryType string public.app-category.video"; do
  /usr/libexec/PlistBuddy -c "Add :$kv" $I
done
# Signed with "-", every build looks like a new app to macOS, and it asks for the camera, microphone and screen again.
# GIBBON_SIGN names a certificate in your keychain, and then it remembers.
codesign --force --sign "${GIBBON_SIGN:--}" --options runtime --entitlements App/$NAME.entitlements $A 2>$B/sign.log || { cat $B/sign.log; echo "Couldn't sign $A."; exit 1 }
du -sh $A
