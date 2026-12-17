#!/usr/bin/env bash
# backup-config.sh — dated tarball of shell + tool dotfiles and ~/bin, keep last 5.
#
# Usage:
#   backup-config.sh           # dry run: shows what would be archived and pruned
#   backup-config.sh --yes     # write ~/backups/config-YYYY-MM-DD.tar.gz + rotate
#   backup-config.sh --list    # list existing backups
#
# Flags:
#   -y, --yes     actually write the archive and rotate old ones
#   -l, --list    list existing backups (no archive written)
#   -k, --keep N  how many archives to keep (default 5)
#   -q, --quiet   less chatter
#   -h, --help    show this help
#
# Scope: the dotfiles listed in CANDIDATES below (only those that exist) + ~/bin.
# Writes only inside ~/backups. Never touches anything else.
set -uo pipefail

. "$(dirname "$(readlink -f "$0")")/lib/common.sh"
DEVCTL_SELF="$0"

LIST=0
KEEP=5

while [ $# -gt 0 ]; do
  if devctl_parse_common "$1"; then shift; continue; fi
  case "$1" in
    -l|--list) LIST=1 ;;
    -k|--keep) shift; KEEP="${1:-5}" ;;
    --keep=*)  KEEP="${1#--keep=}" ;;
    *) echo "Unknown flag: $1 (try --help)" >&2; exit 2 ;;
  esac
  shift
done

case "$KEEP" in ''|*[!0-9]*) echo "--keep needs a positive integer" >&2; exit 2 ;; esac
[ "$KEEP" -ge 1 ] || { echo "--keep must be >= 1" >&2; exit 2; }

BACKUP_DIR="${DEVCTL_BACKUP_DIR:-$HOME/backups}"
TODAY="$(date +%F)"
ARCHIVE="$BACKUP_DIR/config-$TODAY.tar.gz"

if [ $LIST -eq 1 ]; then
  if ls "$BACKUP_DIR"/config-*.tar.gz >/dev/null 2>&1; then
    for f in "$BACKUP_DIR"/config-*.tar.gz; do
      printf '%8s  %s\n' "$(humanize "$(stat -c %s "$f")")" "$f"
    done
  else
    echo "No backups in $BACKUP_DIR yet."
  fi
  exit 0
fi

# Candidates: everything that exists from this list is archived.
CANDIDATES=(
  .zshrc .zshenv .zprofile .zsh_aliases .zsh_functions
  .bashrc .bash_profile .profile .bash_aliases
  .gitconfig .gitignore_global
  .inputrc .vimrc .tmux.conf .npmrc .curlrc .wgetrc
  .config/gh .config/git .config/nvim .config/kitty .config/alacritty
  .config/starship.toml .config/fish .config/htop .config/bat
  bin
)

ITEMS=()
for c in "${CANDIDATES[@]}"; do
  [ -e "$HOME/$c" ] && ITEMS+=("$c")
done

if [ ${#ITEMS[@]} -eq 0 ]; then
  echo "No config files found to back up." >&2
  exit 1
fi

[ $DEVCTL_QUIET -eq 0 ] && section "Would archive → $ARCHIVE"
for c in "${ITEMS[@]}"; do
  if [ -d "$HOME/$c" ]; then
    printf '  %10s  %s/\n' "$(humanize_kb "$(dir_size_kb "$HOME/$c")")" "$c"
  else
    printf '  %10s  %s\n' "$(humanize "$(stat -c %s "$HOME/$c")")" "$c"
  fi
done

# Rotation preview: list existing archives (including today's, if present),
# then after-creation count, oldest beyond KEEP would go.
mapfile -t EXISTING < <(ls -1 "$BACKUP_DIR"/config-*.tar.gz 2>/dev/null | sort)
TO_REMOVE=()
POST=("${EXISTING[@]}")
if ! printf '%s\n' "${EXISTING[@]}" | grep -qxF "$ARCHIVE"; then
  POST+=("$ARCHIVE")
fi
COUNT=${#POST[@]}
if [ "$COUNT" -gt "$KEEP" ]; then
  for ((i = 0; i < COUNT - KEEP; i++)); do
    TO_REMOVE+=("${POST[$i]}")
  done
fi

if [ $DEVCTL_QUIET -eq 0 ]; then
  echo
  [ $DEVCTL_QUIET -eq 0 ] && printf 'Keeping last %d archive(s); %d existing.\n' "$KEEP" "${#EXISTING[@]}"
  for f in "${TO_REMOVE[@]}"; do
    printf '  would prune (oldest): %s\n' "$f"
  done
fi

if [ "${DEVCTL_YES:-0}" -ne 1 ]; then
  require_yes "archive not written" || true
  devctl_log "backup dry-run: ${#ITEMS[@]} items -> $ARCHIVE"
  exit 0
fi

mkdir -p "$BACKUP_DIR" || { echo "Cannot create $BACKUP_DIR" >&2; exit 1; }
tmp="${ARCHIVE}.tmp.$$"
if tar -czf "$tmp" -C "$HOME" -- "${ITEMS[@]}" 2>/dev/null; then
  mv -f -- "$tmp" "$ARCHIVE"
else
  rm -f -- "$tmp"
  echo "tar failed; no archive written." >&2
  exit 1
fi

for f in "${TO_REMOVE[@]}"; do
  [ -f "$f" ] && rm -f -- "$f"
done

echo
printf 'Wrote %s (%s)\n' "$ARCHIVE" "$(humanize "$(stat -c %s "$ARCHIVE")")"
printf 'Archived %d item(s), pruned %d old archive(s), keeping %d.\n' \
  "${#ITEMS[@]}" "${#TO_REMOVE[@]}" "$KEEP"
devctl_log "backup --yes: $ARCHIVE ($(stat -c %s "$ARCHIVE") bytes), ${#ITEMS[@]} items, pruned ${#TO_REMOVE[@]}"
exit 0
