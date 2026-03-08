#!/bin/bash
# stop.sh — Stop the Power Mode overlay app

PID_FILE="/tmp/claude-power-mode.pid"
SOCKET_PATH="${POWER_MODE_SOCKET:-/tmp/claude-power-mode.sock}"

if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if kill -0 "$PID" 2>/dev/null; then
        kill "$PID"
        echo "Power Mode overlay stopped (PID: $PID)"
    fi
    rm -f "$PID_FILE"
fi

rm -f "$SOCKET_PATH"
