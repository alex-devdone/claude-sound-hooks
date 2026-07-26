# claude-sound-hooks — hear what Claude Code is doing, wherever it runs

Five stock macOS alert sounds wired to Claude Code hooks: session start, task
done, waiting on you, file written, tool failed. The useful part is the second
half — a Claude running on a box across the world plays its sounds **on the
laptop in front of you**, over the ssh connection you already have open.

```bash
./install.sh            # this Mac: player + sound server + hooks
./install.sh mini vpc   # those hosts: player + hooks, sounds come back here
```

## Why

Agents run long. You alt-tab away, and then either you babysit the terminal or
you miss the "waiting for your answer" prompt for ten minutes. A sound fixes it —
until half your sessions live on a remote box, where `afplay` plays to nobody.

So the player has two modes and picks by itself:

| where | what it does |
|---|---|
| the Mac you're at | `afplay` |
| a box `install.sh <host>` set up, or anything without `afplay` | `GET localhost:19432/<sound>` |

Port `19432` on the remote is an ssh `RemoteForward` back to your Mac, where a
tiny launchd-managed HTTP server hands the name to this same script — which
now finds itself local, and plays it. That's the whole trick: no daemon on the
remote, no notification service, no account.

## Install

```bash
git clone https://github.com/alex-devdone/claude-sound-hooks.git ~/work/claude-sound-hooks
cd ~/work/claude-sound-hooks && ./install.sh
```

Symlinks the repo to `~/.claude/sounds`, adds the hooks to
`~/.claude/settings.json` (backing up the old one), and loads the sound server
under launchd so it survives reboots. Re-runnable — the hooks are replaced, not
duplicated.

## Remote hosts

```bash
./install.sh mini vpc
```

Copies the player, adds the same hooks, and drops a `forward` marker next to it
so that box always sends its sounds here — the point of the exercise even when
the remote is itself a Mac.

Each host needs the reverse tunnel in your `~/.ssh/config`:

```sshconfig
Host vpc
  HostName 203.0.113.10
  RemoteForward 19432 localhost:19432
```

One `Host mini*` / `Host vpc*` block covers every variant of a host, since ssh
accumulates `RemoteForward` across matching blocks.

Already connected when you added that? The tunnel only exists for sessions
started after the change — reconnect.

## The hooks

| event | matcher | sound | plays |
|---|---|---|---|
| `SessionStart` | — | session-start | Hero |
| `Stop` | — | task-complete | Glass |
| `PostToolUse` | `AskUserQuestion` | waiting-input | Ping |
| `PostToolUse` | `Edit`, `Write` | file-modified | Tink |
| `PostToolUseFailure` | `Bash` | command-warning | Basso |

`PostToolUseFailure` is a real Claude Code event, so the failure sound needs no
wrapper script sniffing exit codes out of the tool result — a whole category of
"why isn't this firing" that used to be a script.

## Turning individual sounds off

Drop a `sound-hooks.conf` next to `play-sound.sh` (gitignored):

```bash
FILE_MODIFIED=0
COMMAND_WARNING=0
```

The name is the sound in upper snake case. Anything not listed plays.

## Notes

- **Silence during Sleep focus.** On macOS the player asks Shortcuts for the
  current focus and stays quiet if it's `Sleep`. This needs a Shortcut named
  `currentFocusName` that returns it; without one the check is a no-op and
  everything plays.
- **Swap the sounds.** Drop a file named after a hook into `sounds/` —
  `sounds/task-complete.mp3`, `sounds/command-warning.aiff`, anything `afplay`
  opens — and it wins over the stock one. See [`sounds/README.md`](sounds/).
  Your audio is gitignored, so this repo ships none and inherits nobody's
  licence.
- **The server binds all interfaces** so both IPv4 and IPv6 loopback reach it.
  Fine behind a tailnet or a firewall; on an open network anyone who can reach
  port 19432 can make your Mac beep.
- **Nothing to uninstall but three things:** `launchctl unload
  ~/Library/LaunchAgents/com.claude.sound-server.plist`, delete the plist,
  remove the hooks from `~/.claude/settings.json`.

MIT.
