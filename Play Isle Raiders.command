#!/bin/bash
# Double-click on a Mac to host the game for everyone on the home network.
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! command -v node >/dev/null && [ -s "$HOME/.nvm/nvm.sh" ]; then . "$HOME/.nvm/nvm.sh"; fi
if ! command -v node >/dev/null; then
  echo "This needs Node.js. Install it from https://nodejs.org, then double-click this again."
  read -n 1 -s -r -p "Press any key to close."
  exit 1
fi
export ISLE_RESTARTS=1
node tools/play.mjs --open
while [ $? -eq 75 ]; do node tools/play.mjs; done
