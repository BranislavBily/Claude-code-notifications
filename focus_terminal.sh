#!/bin/bash
TTY_PATH="$1"
osascript <<APPLESCRIPT
tell application "Terminal"
    activate
    repeat with w from 1 to count of windows
        repeat with t from 1 to count of tabs of window w
            if tty of tab t of window w is "$TTY_PATH" then
                set selected of tab t of window w to true
                set frontmost of window w to true
                return
            end if
        end repeat
    end repeat
end tell
APPLESCRIPT
