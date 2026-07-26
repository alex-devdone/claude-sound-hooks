#!/bin/bash
# Play one Claude Code notification sound.
#   play-sound.sh session-start|task-complete|waiting-input|file-modified|command-warning
#
# On the Mac you're sitting at, plays with afplay. On a remote box, pokes the
# sound server over the ssh RemoteForward so the sound comes out here instead.

SOUND="$1"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT=19432

# Per-sound off switch, e.g. FILE_MODIFIED=0 in sound-hooks.conf (see README).
[[ -f "$DIR/sound-hooks.conf" ]] && source "$DIR/sound-hooks.conf"
KEY=$(printf '%s' "$SOUND" | tr 'a-z-' 'A-Z_')
[[ "${!KEY:-1}" == "0" ]] && exit 0

# Stay quiet while the Sleep focus is on. No such Shortcut -> empty -> plays.
if [[ "$(uname)" == "Darwin" ]]; then
  focus=$(shortcuts run "currentFocusName" 2>/dev/null | tr -d '[:space:]')
  [[ "$focus" == "Sleep" ]] && exit 0
fi

# Forward when install.sh marked this box as remote, or there's nothing to play
# with. SOUND_LOCAL=1 is how the server calls us — it stops a forwarding loop.
if [[ -z "${SOUND_LOCAL:-}" ]] && { [[ -f "$DIR/forward" ]] || ! command -v afplay >/dev/null; }; then
  curl -s --max-time 1 "http://localhost:$PORT/$SOUND" >/dev/null 2>&1 &
  exit 0
fi

# Anything you drop in sounds/ wins; otherwise a stock macOS alert sound.
case "$SOUND" in
  session-start)   STOCK=Hero ;;
  task-complete)   STOCK=Glass ;;
  waiting-input)   STOCK=Ping ;;
  file-modified)   STOCK=Tink ;;
  command-warning) STOCK=Basso ;;
  *)               STOCK=Pop ;;
esac

FILE=$(ls "$DIR/sounds/$SOUND".* 2>/dev/null | head -1)
[[ -f "$FILE" ]] || FILE="/System/Library/Sounds/$STOCK.aiff"

afplay "$FILE" &
