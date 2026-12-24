#!/usr/bin/env bash
# Fills a copy of the julicher-games repo with this game's entry, ready for a pull request.
#   tools/build_web.sh && tools/site_entry.sh ../julicher-games
# First publish build/isle-raiders-web.zip as a GitHub release named v<release in data/net.json>, and never change it after.
set -euo pipefail
cd "$(dirname "$0")/.."
SITE="${1:?folder of the julicher-games copy}"
ZIP=build/isle-raiders-web.zip
VERSION=$(python3 -c "import json;print(json.load(open('data/net.json'))['release'])")
PROTOCOL=$(python3 -c "import json;print(json.load(open('data/net.json'))['version'])")
SIZE=$(wc -c < "$ZIP" | tr -d ' ')
SUM=$( (sha256sum "$ZIP" 2>/dev/null || shasum -a 256 "$ZIP") | cut -d' ' -f1)
mkdir -p "$SITE/games/isle-raiders"
cp site/isle-raiders.jpg "$SITE/games/isle-raiders/"
cat > "$SITE/games/isle-raiders/game.json" <<J
{
  "id": "isle-raiders",
  "name": "Isle Raiders",
  "blurb": "Something is rowing in out of the fog. Place your squads, build walls and towers, pick a house to call your own, and train a dragon. Hold out through eight waves of raiders, rats and witches, alone or online with up to six players.",
  "image": "isle-raiders.jpg",
  "authors": ["Dan Julicher"],
  "contact": "github:N9RGK",
  "source": "https://github.com/N9RGK/isle-raiders",
  "license": "MIT",
  "play": {
    "url": "https://github.com/N9RGK/isle-raiders/releases/download/v$VERSION/isle-raiders-web.zip",
    "size": $SIZE,
    "sha256": "$SUM"
  },
  "network": { "app": "isle-raiders", "versions": ["$PROTOCOL"], "joinLink": true }
}
J
echo "Entry for $VERSION written. Check it: cd $SITE && node tools/validate.mjs games/isle-raiders --fetch"
