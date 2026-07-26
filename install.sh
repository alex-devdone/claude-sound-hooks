#!/bin/bash
# install.sh                 install on this machine
# install.sh host [host...]  install the player on remote machines over ssh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT=19432

if (( $# )); then
  for host in "$@"; do
    # The 'forward' marker is what stops a remote Mac from playing its own
    # sounds into an empty room.
    ssh "$host" 'mkdir -p ~/.claude/sounds && touch ~/.claude/sounds/forward'
    scp -q "$REPO/play-sound.sh" "$host:.claude/sounds/play-sound.sh"
    ssh "$host" 'chmod +x ~/.claude/sounds/play-sound.sh'
    ssh "$host" python3 - < "$REPO/add-hooks.py"
    echo "$host: done — needs 'RemoteForward $PORT localhost:$PORT' in its ~/.ssh/config block"
  done
  exit 0
fi

mkdir -p "$HOME/.claude"
if [[ -e "$HOME/.claude/sounds" && ! -L "$HOME/.claude/sounds" ]]; then
  mv "$HOME/.claude/sounds" "$HOME/.claude/sounds.bak"
  echo "existing ~/.claude/sounds moved to ~/.claude/sounds.bak"
fi
ln -sfn "$REPO" "$HOME/.claude/sounds"
python3 "$REPO/add-hooks.py"

if [[ "$(uname)" != "Darwin" ]]; then
  echo "not macOS — player installed; it will forward to a Mac over ssh -R $PORT:localhost:$PORT"
  exit 0
fi

PLIST="$HOME/Library/LaunchAgents/com.claude.sound-server.plist"
mkdir -p "$(dirname "$PLIST")"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.claude.sound-server</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$REPO/sound-server.sh</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/tmp/claude-sound-server.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/claude-sound-server.log</string>
</dict>
</plist>
EOF

launchctl unload "$PLIST" 2>/dev/null || true
launchctl load "$PLIST"
echo "sound server on port $PORT (launchd com.claude.sound-server, log /tmp/claude-sound-server.log)"
