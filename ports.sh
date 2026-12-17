#!/usr/bin/env bash
# ports.sh — what is listening, and who owns it.
#
# Usage:
#   ports.sh                 # list listening TCP/UDP ports with process + cwd
#   ports.sh 3000            # show only that port
#   ports.sh --kill 3000     # kill the process on a port (typed confirmation)
#   ports.sh --json          # machine-readable-ish raw `ss` lines
#
# Flags:
#   -k, --kill PORT  terminate the process listening on PORT
#   -j, --json       raw ss output
#   -q, --quiet      no header
#   -h, --help       show this help
set -uo pipefail

. "$(dirname "$(readlink -f "$0")")/lib/common.sh"
DEVCTL_SELF="$0"

KILL_PORT=""
JSON=0
FILTER=""

while [ $# -gt 0 ]; do
  if devctl_parse_common "$1"; then shift; continue; fi
  case "$1" in
    -k|--kill) KILL_PORT="${2:-}"; shift ;;
    -j|--json) JSON=1 ;;
    [0-9]*)    FILTER="$1" ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

if ! have ss; then echo "ss not found (install iproute2)" >&2; exit 1; fi

# pid -> cwd (best effort, needs permission for others' processes)
pid_cwd() {
  local pid=$1
  [ -z "$pid" ] && { echo "-"; return; }
  readlink -f "/proc/$pid/cwd" 2>/dev/null || echo "-"
}

if [ -n "$KILL_PORT" ]; then
  line=$(ss -tulpnH 2>/dev/null | awk -v p=":$KILL_PORT" '$5 ~ p"$" {print; exit}')
  if [ -z "$line" ]; then
    echo "Nothing listening on port $KILL_PORT." >&2
    exit 1
  fi
  pid=$(sed -n 's/.*pid=\([0-9]*\).*/\1/p' <<<"$line")
  pname=$(sed -n 's/.*users:((\"\([^\"]*\)\".*/\1/p' <<<"$line")
  echo "Port $KILL_PORT -> pid ${pid:-?} (${pname:-unknown})"
  echo "cwd: $(pid_cwd "$pid")"
  echo
  confirm "Kill this process? It will be sent SIGTERM." || { echo "Cancelled."; exit 1; }
  kill "$pid" 2>/dev/null || { echo "Could not signal $pid" >&2; exit 1; }
  # give it 3 seconds, then SIGKILL
  for _ in 1 2 3; do
    kill -0 "$pid" 2>/dev/null || { echo "Stopped pid $pid."; devctl_log "ports --kill $KILL_PORT pid=$pid"; exit 0; }
    sleep 1
  done
  echo "Still alive; sending SIGKILL."
  kill -9 "$pid" 2>/dev/null
  devctl_log "ports --kill $KILL_PORT pid=$pid SIGKILL"
  echo "Killed pid $pid."
  exit 0
fi

if [ $JSON -eq 1 ]; then
  ss -tulpn 2>/dev/null
  exit 0
fi

[ "${DEVCTL_QUIET:-0}" -eq 1 ] || printf '%-7s %-7s %-8s %-20s %s\n' "PROTO" "PORT" "PID" "PROCESS" "CWD"
[ "${DEVCTL_QUIET:-0}" -eq 1 ] || printf '%s\n' "$(printf '%.0s-' {1..90})"

n=0
declare -A seen
while read -r proto state recvq sendq local peer proc; do
  [ "$proto" = "Netid" ] && continue
  [ -z "${local:-}" ] && continue
  port="${local##*:}"
  port="${port%%%*}"
  [ -n "$FILTER" ] && [ "$port" != "$FILTER" ] && continue
  pid=$(sed -n 's/.*pid=\([0-9]*\).*/\1/p' <<<"$proc")
  pname=$(sed -n 's/.*users:((\"\([^\"]*\)\".*/\1/p' <<<"$proc")
  [ -z "$pname" ] && pname="-"
  key="$proto:$port:$pid"
  [ -n "${seen[$key]:-}" ] && continue
  seen[$key]=1
  cwd="$(pid_cwd "$pid")"
  [ ${#cwd} -gt 48 ] && cwd="…${cwd: -47}"
  printf '%-7s %-7s %-8s %-20s %s\n' "$proto" "$port" "${pid:--}" "${pname:0:20}" "$cwd"
  n=$((n+1))
done < <(ss -tulpnH 2>/dev/null)

[ "${DEVCTL_QUIET:-0}" -eq 1 ] || { echo; echo "$n listening socket(s)."; }
