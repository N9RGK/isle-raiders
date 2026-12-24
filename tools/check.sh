#!/usr/bin/env bash
# Run this before every commit.   tools/check.sh            rules tests, and every script must load
#                                 tools/check.sh balance    plays whole games with bots (about 3 minutes)
#                                 tools/check.sh shots      plays on screen, saves pictures in build/shots/
#                                 tools/check.sh golden     rewrites golden files after a deliberate change
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --import >/dev/null 2>&1 || true
case "${1:-}" in
  balance) "$GODOT" --headless -s tests/balance.gd | grep won ;;
  shots)
    RUN=("$GODOT" --resolution 1280x720 -s tests/shot.gd)
    if [ "$(uname)" = Linux ] && [ -z "${DISPLAY:-}" ]; then
      RUN=(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 -s tests/shot.gd)
    fi
    "${RUN[@]}" ;;
  golden) "$GODOT" --headless -s tests/run.gd -- --update ;;
  *)
    LOG=$("$GODOT" --headless -s tests/run.gd 2>&1) || { echo "$LOG"; exit 1; }
    echo "$LOG" | grep passed
    LOG=$("$GODOT" --headless -s tests/screens.gd 2>&1) || { echo "$LOG"; exit 1; }
    echo "screens change cleanly"
    # Loading the main scene compiles every script the game uses.
    LOG=$("$GODOT" --headless --quit-after 30 2>&1 || true)
    if echo "$LOG" | grep -E "SCRIPT ERROR|Parse Error|Failed to load"; then exit 1; fi
    echo "game starts" ;;
esac
