#!/usr/bin/env bash
# repos.sh — every git repo under your home, one line each.
#
# Usage:
#   repos.sh              # all repos: path, branch, dirty files, ahead/behind, last commit
#   repos.sh --dirty      # only repos with uncommitted changes
#   repos.sh --unpushed   # only repos with commits not pushed
#   repos.sh --root DIR   # scan somewhere else than $HOME
#
# Flags:
#   -d, --dirty       only dirty repos
#   -u, --unpushed    only repos ahead of upstream
#   -r, --root DIR    scan root (default: $HOME)
#   -m, --maxdepth N  search depth (default: 5)
#   -q, --quiet       summary line only
#   -h, --help        show this help
set -uo pipefail

. "$(dirname "$(readlink -f "$0")")/lib/common.sh"
DEVCTL_SELF="$0"

ONLY_DIRTY=0
ONLY_UNPUSHED=0
ROOT="$HOME"
MAXDEPTH=5

while [ $# -gt 0 ]; do
  if devctl_parse_common "$1"; then shift; continue; fi
  case "$1" in
    -d|--dirty)    ONLY_DIRTY=1 ;;
    -u|--unpushed) ONLY_UNPUSHED=1 ;;
    -r|--root)     ROOT="${2:-$HOME}"; shift ;;
    -m|--maxdepth) MAXDEPTH="${2:-5}"; shift ;;
    *) echo "Unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -d "$ROOT" ] || { echo "Not a directory: $ROOT" >&2; exit 2; }

GIT=(git -c core.quotePath=false --no-optional-locks)

mapfile -t GITDIRS < <(
  find "$ROOT" -maxdepth "$MAXDEPTH" \
    \( -name node_modules -o -name .cache -o -name .npm -o -name .Trash -o -name Trash -o -name .local -o -name .config \) -prune -o \
    -type d -name .git -prune -print 2>/dev/null | sort
)

total=0 dirty_n=0 unpushed_n=0

printf '%-42s %-18s %-7s %-8s %s\n' "REPO" "BRANCH" "DIRTY" "AHEAD/BEH" "LAST COMMIT"
printf '%s\n' "$(printf '%.0s-' {1..110})"

for g in "${GITDIRS[@]}"; do
  repo="$(dirname "$g")"
  [ -d "$repo" ] || continue
  # skip bare repos / worktrees internals
  total=$((total+1))

  branch=$("${GIT[@]}" -C "$repo" rev-parse --abbrev-ref HEAD 2>/dev/null) || branch="?"
  [ -z "$branch" ] && branch="(detached)"

  dirty=$("${GIT[@]}" -C "$repo" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  [ -z "$dirty" ] && dirty=0

  ab=$("${GIT[@]}" -C "$repo" rev-list --left-right --count '@{u}...HEAD' 2>/dev/null | tr -s ' \t' ' ')
  if [ -n "$ab" ]; then
    behind=${ab%% *}; ahead=${ab##* }
  else
    behind="-"; ahead="-"
  fi

  last=$("${GIT[@]}" -C "$repo" log -1 --format='%cr|%s' 2>/dev/null)
  when=${last%%|*}; subj=${last#*|}
  [ -z "$last" ] && { when="(no commits)"; subj=""; }

  [ "$dirty" -gt 0 ] && dirty_n=$((dirty_n+1))
  { [ "$ahead" != "-" ] && [ "$ahead" -gt 0 ] 2>/dev/null; } && unpushed_n=$((unpushed_n+1))

  if [ $ONLY_DIRTY -eq 1 ] && [ "$dirty" -eq 0 ]; then continue; fi
  if [ $ONLY_UNPUSHED -eq 1 ]; then
    case "$ahead" in ''|'-'|0) continue ;; esac
  fi

  disp="${repo/#$HOME/~}"
  [ ${#disp} -gt 42 ] && disp="…${disp: -41}"
  [ ${#subj} -gt 44 ] && subj="${subj:0:43}…"

  printf '%-42s %-18s %-7s %-8s %s · %s\n' \
    "$disp" "${branch:0:18}" "$dirty" "${ahead}/${behind}" "$when" "$subj"
done

[ "${DEVCTL_QUIET:-0}" -eq 1 ] && exit 0
echo
printf '%d repos · %d dirty · %d with unpushed commits\n' "$total" "$dirty_n" "$unpushed_n"
