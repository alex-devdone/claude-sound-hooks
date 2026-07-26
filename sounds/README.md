# Drop your own sounds here

A file named after a hook wins over the stock macOS alert. Any format `afplay`
opens — `.mp3`, `.aiff`, `.wav`, `.m4a`. The extension isn't checked, the name is.

| put here | replaces | fires on |
|---|---|---|
| `session-start.*` | Hero | a session starts |
| `task-complete.*` | Glass | Claude stops and hands back to you |
| `waiting-input.*` | Ping | it asks you a question |
| `file-modified.*` | Tink | an Edit or Write lands |
| `command-warning.*` | Basso | a Bash tool call fails |

Everything in this folder except this README is gitignored, so your audio stays
yours and the repo ships none.

The stock set lives in `/System/Library/Sounds` — `Basso Blow Bottle Frog Funk
Glass Hero Morse Ping Pop Purr Sosumi Submarine Tink`. To use a different stock
one, edit the `case` in `../play-sound.sh` rather than copying a file here.
