#!/bin/bash
# trigger.sh — Sends power mode events to the overlay app via Unix socket
# Called by Claude Code hooks (PostToolUse, UserPromptSubmit, Stop)

LOG="/tmp/claude-power-mode-debug.log"
echo "[$(date)] trigger.sh called with args: $@" >> "$LOG"

SOCKET_PATH="${POWER_MODE_SOCKET:-/tmp/claude-power-mode.sock}"
EVENT_TYPE="${1:-unknown}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "[$(date)] SOCKET_PATH=$SOCKET_PATH EVENT_TYPE=$EVENT_TYPE SCRIPT_DIR=$SCRIPT_DIR" >> "$LOG"

# Auto-start overlay if not running
if [ ! -S "$SOCKET_PATH" ]; then
    echo "[$(date)] Socket not found, auto-starting overlay..." >> "$LOG"
    "$SCRIPT_DIR/start.sh" >> "$LOG" 2>&1 &
    for i in 1 2 3 4 5; do
        [ -S "$SOCKET_PATH" ] && break
        sleep 0.5
    done
    if [ ! -S "$SOCKET_PATH" ]; then
        echo "[$(date)] ERROR: Failed to start overlay, socket still missing" >> "$LOG"
        exit 0
    fi
    echo "[$(date)] Overlay started, socket exists" >> "$LOG"
fi

# Read hook input from stdin
HOOK_INPUT=""
if [ ! -t 0 ]; then
    HOOK_INPUT=$(cat)
fi

echo "[$(date)] HOOK_INPUT=$HOOK_INPUT" >> "$LOG"

# Transform hook JSON to event JSON using env vars (safe from injection)
export POWER_MODE_EVENT_TYPE="$EVENT_TYPE"
export POWER_MODE_HOOK_INPUT="$HOOK_INPUT"

EVENT_JSON=$(python3 -c "
import json, os, time

event_type = os.environ.get('POWER_MODE_EVENT_TYPE', 'unknown')
hook_input = os.environ.get('POWER_MODE_HOOK_INPUT', '')

try:
    data = json.loads(hook_input) if hook_input.strip() else {}
except Exception:
    data = {}

# Claude Code uses 'tool_name' not 'tool' in hook stdin
tool = data.get('tool_name', data.get('tool', ''))
file_path = data.get('tool_input', {}).get('file_path', '')

event = {
    'event': event_type,
    'tool': tool,
    'file_path': file_path,
    'timestamp': time.time()
}
print(json.dumps(event))
" 2>/dev/null)

if [ -z "$EVENT_JSON" ]; then
    EVENT_JSON="{\"event\":\"${EVENT_TYPE}\",\"timestamp\":$(date +%s)}"
fi

echo "[$(date)] EVENT_JSON=$EVENT_JSON" >> "$LOG"

# Send to overlay via Unix socket (using Python for reliable delivery)
POWER_MODE_SEND_JSON="$EVENT_JSON" POWER_MODE_SEND_SOCK="$SOCKET_PATH" python3 -c "
import socket, sys, os
try:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(1)
    s.connect(os.environ['POWER_MODE_SEND_SOCK'])
    s.sendall(os.environ['POWER_MODE_SEND_JSON'].encode())
    s.close()
except Exception as e:
    print(f'Send error: {e}', file=sys.stderr)
" 2>>"$LOG" &

echo "[$(date)] Event sent" >> "$LOG"
exit 0
