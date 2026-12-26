#!/bin/zsh
# Draws the picture behind the install window and puts it in Looks/installer.tiff. About two minutes.
set -e; cd "$(dirname "$0")/.."; W=$(mktemp -d); trap 'rm -rf $W' EXIT
swiftc -O -suppress-warnings tools/installer.swift -o $W/draw
$W/draw $W/window@2x.png ${1:-500}
sips -z 460 720 -s dpiWidth 72 -s dpiHeight 72 $W/window@2x.png --out $W/window.png >/dev/null
sips -s dpiWidth 144 -s dpiHeight 144 $W/window@2x.png >/dev/null
tiffutil -cathidpicheck $W/window.png $W/window@2x.png -out Looks/installer-big.tiff >/dev/null
tiffutil -lzw Looks/installer-big.tiff -out Looks/installer.tiff >/dev/null; rm Looks/installer-big.tiff
ls -lh Looks/installer.tiff
