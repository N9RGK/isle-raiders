#!/usr/bin/env bash
# Makes the browser version in build/web/ and a zip of it for games.julicher.net.
# Needs Godot (set GODOT if it is not called "godot") and its web export templates.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
tools/check.sh  # never ship a build that fails its checks
rm -rf build/web && mkdir -p build/web
# Every build gets its own file names: the site's cache can hold an old .js for hours.
TAG="isle-$(find audio core data game net ui view tools project.godot export_presets.cfg -type f | LC_ALL=C sort | xargs cat | cksum | cut -d' ' -f1)"
"$GODOT" --headless --export-release Web "build/web/$TAG.html"
mv "build/web/$TAG.html" build/web/index.html
rm -f build/web/*.import
SIZE=$(du -sk build/web | cut -f1)
echo "build/web is $((SIZE / 1024)) MB (the site allows 50)"
[ "$SIZE" -lt 51200 ] || { echo "Too big for games.julicher.net"; exit 1; }
rm -f build/isle-raiders-web.zip
(cd build/web && zip -q -9 -r ../isle-raiders-web.zip .)
echo "build/isle-raiders-web.zip is ready"
