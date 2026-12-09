#!/usr/bin/env bash
# restic backup of selected $HOME folders to kea (user "restic", SFTP jailed to the repo).
# Usage: backup.bash [backup|prune|snapshots|<any restic command>]
#   backup (default): new snapshot
#   prune: apply retention, prune, check a subset of the data
# Runs from the systemd user timers restic-backup.timer (daily) and restic-prune.timer (weekly).
set -euo pipefail

script_dir=$(dirname "$(readlink -f "$0")")
export RESTIC_REPOSITORY="sftp:restic@kea.local:/cosinus"
export RESTIC_PASSWORD_FILE="$HOME/.config/restic/password"
sftp=(-o "sftp.command=ssh -i $HOME/.ssh/restic_kea -o IdentitiesOnly=yes -o BatchMode=yes restic@kea.local -s sftp")

cmd=${1:-backup}; shift || true
case "$cmd" in
  backup)
    restic "${sftp[@]}" backup "$HOME" "$@" \
      --exclude-file "$script_dir/restic-exclude.txt" \
      --exclude-caches \
      --one-file-system
    ;;
  prune)
    restic "${sftp[@]}" forget --keep-daily 7 --keep-weekly 4 --keep-monthly 12 --prune
    restic "${sftp[@]}" check --read-data-subset=5%
    ;;
  *)
    restic "${sftp[@]}" "$cmd" "$@"
    ;;
esac
