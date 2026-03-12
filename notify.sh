#!/bin/bash

# Read Claude's notification message from argument or stdin JSON
if [ -n "$1" ]; then
    MESSAGE="$1"
else
    HOOK_INPUT=$(cat)
    MESSAGE=$(echo "$HOOK_INPUT" | jq -r '.message // "Needs your attention"')
fi

# Git branch
GIT_BRANCH=$(git -C "$PWD" branch --show-current 2>/dev/null)
if [ -n "$GIT_BRANCH" ]; then
    SUBTITLE="$GIT_BRANCH"
else
    SUBTITLE=""
fi

# Walk up the process tree to find the TTY of the Terminal shell running Claude
pid=$$
TTY_PATH=""
while [ "$pid" -gt 1 ]; do
    tty_raw=$(ps -p "$pid" -o tty= 2>/dev/null | tr -d ' ')
    if [ -n "$tty_raw" ] && [ "$tty_raw" != "??" ]; then
        TTY_PATH="/dev/$tty_raw"
        break
    fi
    pid=$(ps -p "$pid" -o ppid= 2>/dev/null | tr -d ' ')
done

/opt/homebrew/bin/terminal-notifier \
  -title "Claude Code" \
  -subtitle "$SUBTITLE" \
  -message "$MESSAGE" \
  -group "$TTY_PATH" \
  -execute "focus_terminal.sh $TTY_PATH"
