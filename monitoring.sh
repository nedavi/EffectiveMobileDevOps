#!/bin/bash
set -euo pipefail

PROCESS_NAME="${PROCESS_NAME:-test}"
MONITORING_URL="${MONITORING_URL:-https://test.com/monitoring/test/api}"
LOG_FILE="${LOG_FILE:-/var/log/monitoring.log}"
STATE_DIR="${STATE_DIR:-/var/lib/monitoring}"
STATE_FILE="${STATE_DIR}/${PROCESS_NAME}.pid"

log_message() {
    local msg
    msg="$(date '+%Y-%m-%d %H:%M:%S') - $1"
    mkdir -p "$(dirname "$LOG_FILE")"
    echo "$msg" >> "$LOG_FILE"
}

get_current_pid() {
    local pid
    pid=$(pgrep -xo "$PROCESS_NAME" 2>/dev/null || true)
    echo "$pid"
}

check_restart_and_update_state() {
    local current_pid prev_pid
    current_pid="$1"
    mkdir -p "$STATE_DIR"
    if [ -f "$STATE_FILE" ]; then
        prev_pid="$(cat "$STATE_FILE" 2>/dev/null || true)"
        if [ -n "$prev_pid" ] && [ "$prev_pid" != "$current_pid" ]; then
            log_message "Process ${PROCESS_NAME} restarted (old PID ${prev_pid} -> new PID ${current_pid})"
        fi
    fi
    echo "$current_pid" > "$STATE_FILE"
}

send_heartbeat() {
    local pid
    pid="$1"
    if ! timeout 10 curl --fail -fsS "$MONITORING_URL" -o /dev/null; then
        log_message "ERROR: Monitoring server unreachable or returned HTTP error for process ${PROCESS_NAME} (PID ${pid})"
        return 1
    fi
    return 0
}

oneshot() {
    local pid
    pid="$(get_current_pid)"
    if [ -z "$pid" ]; then
        exit 0
    fi
    check_restart_and_update_state "$pid"
    send_heartbeat "$pid" || exit 1
}

check_cmd() {
    local pid
    pid="$(get_current_pid)"
    if [ -n "$pid" ]; then
        echo "Process ${PROCESS_NAME} is running (PID: ${pid})"
        exit 0
    else
        echo "Process ${PROCESS_NAME} is not running"
        exit 1
    fi
}

case "${1-}" in
    ""|--oneshot)
        oneshot
        ;;
    --check)
        check_cmd
        ;;
    *)
        echo "Usage: $0 [--oneshot|--check]"
        exit 1
        ;;
esac
