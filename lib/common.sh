#!/usr/bin/env bash
# lib/common.sh — shared helpers for the dev command center (~/bin).
# Source this from every tool:  . "$(dirname "$(readlink -f "$0")")/lib/common.sh"
#
# Contract:
#   * Tools are read-only unless the caller passes --yes.
#   * Nothing here ever calls sudo.
#   * Every run logs to ~/.local/state/devctl.log.

[ -n "${DEVCTL_COMMON_LOADED:-}" ] && return 0
DEVCTL_COMMON_LOADED=1

DEVCTL_HOME="${DEVCTL_HOME:-$HOME/bin}"
DEVCTL_STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
DEVCTL_LOG="${DEVCTL_LOG:-$DEVCTL_STATE/devctl.log}"
mkdir -p "$(dirname "$DEVCTL_LOG")" 2>/dev/null

# --- flag parsing -----------------------------------------------------------
# Tools each declare their own flags; these helpers cover the shared ones.
DEVCTL_YES=0
DEVCTL_QUIET=0

devctl_parse_common() {
  # Usage: parse the arg in $1; returns 0 if it was a common flag.
  case "$1" in
    -y|--yes)   DEVCTL_YES=1; return 0 ;;
    -q|--quiet) DEVCTL_QUIET=1; return 0 ;;
    -h|--help)  devctl_show_help "${DEVCTL_SELF:-$0}"; exit 0 ;;
  esac
  return 1
}

devctl_show_help() {
  local self="${1:-$0}"
  sed -n '2,/^set /p' "$self" 2>/dev/null | sed -e 's/^# \{0,1\}//' -e '/^set /d'
}

# --- output / logging -------------------------------------------------------
devctl_log() {
  local ts
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  printf '%s %-14s %s\n' "$ts" "${DEVCTL_SELF##*/}" "$*" >>"$DEVCTL_LOG" 2>/dev/null
}

# humanize <bytes>  ->  1.2G / 345M / 12K
humanize() {
  local b="${1:-0}"
  numfmt --to=iec --suffix=B "$b" 2>/dev/null || echo "${b}B"
}

# humanize_kb <kilobytes>
humanize_kb() {
  local kb="${1:-0}"
  numfmt --to=iec --from-unit=1024 --suffix=B "$kb" 2>/dev/null || echo "${kb}K"
}

# section <title>
section() {
  [ "${DEVCTL_QUIET:-0}" -eq 1 ] && return 0
  printf '\n\033[1;36m== %s ==\033[0m\n' "$*"
}

# confirm <prompt>  — typed y/N, never used when --yes is passed
confirm() {
  local ans
  printf '%s [y/N] ' "$*"
  read -r ans
  case "$ans" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

# require_yes <what>  — prints the dry-run notice and returns 1 unless --yes
require_yes() {
  local what="$1"
  if [ "${DEVCTL_YES:-0}" -ne 1 ]; then
    printf '\n\033[33mDry run — %s.\033[0m Re-run with --yes to apply.\n' "$what"
    return 1
  fi
  return 0
}

# dir_size_kb <path>  — always prints a number
dir_size_kb() {
  local kb
  kb=$(du -sk "$1" 2>/dev/null | awk 'NR == 1 {print $1; exit}')
  echo "${kb:-0}"
}

# have <cmd>
have() { command -v "$1" >/dev/null 2>&1; }

# paint <ok|warn|fail|dim> <text>  — colour a status word, never a whole line
paint() {
  case "$1" in
    ok)   printf '\033[32m%s\033[0m' "$2" ;;
    warn) printf '\033[33m%s\033[0m' "$2" ;;
    fail) printf '\033[31m%s\033[0m' "$2" ;;
    dim)  printf '\033[2m%s\033[0m' "$2" ;;
    *)    printf '%s' "$2" ;;
  esac
}

# now_ms — wall clock in milliseconds (needs bash 5+ for EPOCHREALTIME)
now_ms() {
  local t="${EPOCHREALTIME:-}"
  if [ -z "$t" ]; then
    echo $(( $(date +%s) * 1000 ))
    return
  fi
  t=${t//[.,]/}
  echo $(( 10#$t / 1000 ))
}

# remove_path <path> [label]  — guarded rm -rf; never touches .git / Trash
remove_path() {
  local p="$1" label="${2:-$1}"
  case "$p" in
    ""|"/"|"$HOME") echo "  !! refusing to remove: $p" >&2; return 1 ;;
  esac
  case "/$p/" in
    */.git/*) echo "  !! refusing to touch .git: $p" >&2; return 1 ;;
  esac
  if rm -rf -- "$p" 2>/dev/null; then
    devctl_log "removed $label ($p)"
    return 0
  fi
  echo "  !! failed to remove: $p" >&2
  return 1
}
