# Claude Code — Terminal Notification Hook

Sends a macOS notification whenever Claude Code needs your attention or finishes a task. Clicking the notification focuses the exact Terminal tab where Claude is running.

## How it works

Claude Code exposes hooks that fire on specific events. This setup wires two of them to `terminal-notifier`, which — unlike plain AppleScript — supports an `execute` action on notification click.

| Hook | When it fires |
|------|--------------|
| `Notification` | Claude needs your attention (e.g. waiting for input) |
| `Stop` | Claude finishes a task |

When a notification fires:

1. `notify.sh` reads the notification message (from an argument or from Claude's JSON payload), plus the current git branch, then walks up the process tree to find the TTY of the Terminal session running Claude. This is required, since the tty variable is not valid, if other application than `Terminal` is focused.
2. It sends a notification via `terminal-notifier` with the message (title) and git branch (subtitle).
3. Clicking the notification runs `focus_terminal.sh`, which uses AppleScript to find the Terminal window/tab whose TTY matches and brings it to the front.

> **Terminal.app only** — `focus_terminal.sh` uses AppleScript targeting `Terminal`. If you use a different terminal emulator (iTerm2, Warp, etc.) you will need to rewrite the AppleScript block accordingly. This has not been tested outside of Terminal.app.

## Prerequisites

- macOS
- [Homebrew](https://brew.sh)
- `jq` - For parsing Claude code's message
- `terminal-notifier`

```bash
brew install jq terminal-notifier
```

## Installation

### 1. Copy the scripts

The recommended location is `~/.claude/hooks/`:

```bash
mkdir -p ~/.claude/hooks
cp notify.sh focus_terminal.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/notify.sh ~/.claude/hooks/focus_terminal.sh
```

You can place the scripts anywhere, but you will need to update the paths in the next step to match.

### 2. Configure the Claude Code hook

Open (or create) `~/.claude/settings.json` and add the `Notification` and `Stop` hooks:

```json
{
  "hooks": {
    "Notification": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/notify.sh"
          }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/notify.sh 'Claude has finished the task.'"
          }
        ]
      }
    ]
  }
}
```

If you already have a `settings.json` with other content, merge the `hooks` block in — do not replace the whole file.

The `Stop` hook passes a fixed message string directly as the first argument to `notify.sh`. When `notify.sh` receives an argument it uses it as the notification message instead of reading the JSON payload from stdin — this lets the same script serve both hooks.

`notify.sh` calls `focus_terminal.sh` by name, so update `notify.sh` with your own location of `focus_terminal.sh`.

Example when using `~/.claude.hooks/`
```bash
-execute "~/.claude/hooks/focus_terminal.sh $TTY_PATH"
```

## File overview

| File | Purpose |
|------|---------|
| `notify.sh` | Hook entry point. Accepts an optional message argument; falls back to reading Claude's JSON payload from stdin. Resolves the TTY and fires the notification via `terminal-notifier`. |
| `focus_terminal.sh` | Receives the TTY path as an argument and uses AppleScript to focus the matching Terminal tab. |
| `settings.json` | Example Claude Code settings showing how to register `notify.sh` as a `Notification` hook. |

## Troubleshooting

**No notification appears**
- Confirm `terminal-notifier` is installed: `which terminal-notifier`
- Check that macOS notification permissions are granted for `terminal-notifier` in System Settings → Notifications.
- Run `notify.sh` manually and inspect the output: `echo '{"message":"test"}' | ~/.claude/hooks/notify.sh`

**Clicking the notification does nothing**
- Confirm `focus_terminal.sh` is executable and that the full path in `notify.sh` line 31 is correct.
- Test it directly: `~/.claude/hooks/focus_terminal.sh /dev/ttys001` (replace with your actual TTY from `tty` in your terminal).

**Wrong tab is focused**
- The script walks the process tree from its own PID to find the TTY. If Claude is running inside a subshell or multiplexer (tmux, screen), the TTY resolution may not work correctly.
