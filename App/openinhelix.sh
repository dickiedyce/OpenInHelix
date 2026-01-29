#!/bin/bash
# OpenInHelix - opens files in Helix via Terminal

HELIX_PATH="${HELIX_PATH:-/opt/homebrew/bin/hx}"
TERMINAL_APP="${HELIX_TERMINAL_APP:-Terminal}"

# Get the file path from the arguments
FILE_PATH="$1"

if [ -z "$FILE_PATH" ]; then
    exit 0
fi

# Escape single quotes for AppleScript
escape_for_applescript() {
    echo "$1" | sed "s/\\\\/\\\\\\\\/g" | sed 's/"/\\"/g'
}

ESCAPED_PATH=$(escape_for_applescript "$FILE_PATH")
ESCAPED_HX=$(escape_for_applescript "$HELIX_PATH")

case "${TERMINAL_APP,,}" in
    iterm|iterm2)
        osascript <<EOF
tell application "iTerm"
    activate
    if (count of windows) = 0 then
        create window with default profile
    end if
    tell current session of current window
        write text "$ESCAPED_HX \"$ESCAPED_PATH\""
    end tell
end tell
EOF
        ;;
    ghostty)
        open -na "Ghostty" --args -e "$HELIX_PATH" "$FILE_PATH"
        ;;
    *)
        osascript <<EOF
tell application "Terminal"
    activate
    do script "$ESCAPED_HX \"$ESCAPED_PATH\""
end tell
EOF
        ;;
esac
