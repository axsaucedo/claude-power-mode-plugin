#!/bin/bash
# start.sh — Build (if needed) and launch the Power Mode overlay app

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PLUGIN_ROOT/native/macos/.build/release"
BINARY="$BUILD_DIR/PowerMode"
SOCKET_PATH="${POWER_MODE_SOCKET:-/tmp/claude-power-mode.sock}"

# Check if already running
if [ -S "$SOCKET_PATH" ]; then
    echo "Power Mode overlay is already running."
    exit 0
fi

# Build if binary doesn't exist or source is newer
if [ ! -f "$BINARY" ] || [ "$PLUGIN_ROOT/native/macos/Sources" -nt "$BINARY" ]; then
    echo "Building Power Mode overlay..."
    cd "$PLUGIN_ROOT/native/macos" && swift build -c release 2>&1
    if [ $? -ne 0 ]; then
        echo "Build failed!" >&2
        exit 1
    fi
fi

# Launch in background
export POWER_MODE_SOCKET="$SOCKET_PATH"
export POWER_MODE_CONFIG="$PLUGIN_ROOT/config/defaults.json"
"$BINARY" &
OVERLAY_PID=$!

echo "$OVERLAY_PID" > /tmp/claude-power-mode.pid
echo "Power Mode overlay started (PID: $OVERLAY_PID)"
