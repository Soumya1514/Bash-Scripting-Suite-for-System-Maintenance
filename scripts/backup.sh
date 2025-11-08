#!/usr/bin/env bash
set -Eeuo pipefail

# -------- Config (you can edit) --------
SOURCE_DIRS=("$HOME/maintenance" "$HOME/Documents")
PREFERRED_BACKUP_ROOT="/mnt/d/Backups"              # use D: if available
FALLBACK_BACKUP_ROOT="/mnt/c/Backups"               # otherwise use C:
KEEP_LAST=7
LOG_FILE="$HOME/maintenance/logs/backup.log"
TS="$(date +'%Y-%m-%d_%H-%M-%S')"
ARCHIVE_NAME="backup_${TS}.tar.gz"
# --------------------------------------

log(){ echo "[$(date +'%F %T')] $*" | tee -a "$LOG_FILE"; }
trap 'log "ERROR: line $LINENO exit=$?"' ERR

pick_backup_root(){
  if mount | grep -q " on /mnt/d "; then
    echo "$PREFERRED_BACKUP_ROOT"
  else
    echo "$FALLBACK_BACKUP_ROOT"
  fi
}

main(){
  # Pick a valid destination root
  BACKUP_ROOT="$(pick_backup_root)"
  mkdir -p "$BACKUP_ROOT"

  # Filter sources that actually exist/readable
  VALID_SOURCES=()
  for s in "${SOURCE_DIRS[@]}"; do
    if [ -r "$s" ]; then
      VALID_SOURCES+=("$s")
    else
      log "WARN: Skipping missing/unreadable source: $s"
    fi
  done

  if [ "${#VALID_SOURCES[@]}" -eq 0 ]; then
    log "No valid sources to back up. Aborting."
    exit 1
  fi

  ARCHIVE_PATH="${BACKUP_ROOT}/${ARCHIVE_NAME}"
  log "Starting backup → $ARCHIVE_PATH"

  # Create tarball; ignore unreadable files and keep going
  # Using --ignore-failed-read prevents exit=2 if a file disappears during archiving
  tar -czf "$ARCHIVE_PATH" --ignore-failed-read --absolute-names "${VALID_SOURCES[@]}" 2>>"$LOG_FILE"

  # Verify archive
  if tar -tzf "$ARCHIVE_PATH" >/dev/null 2>&1; then
    SIZE=$(du -h "$ARCHIVE_PATH" | cut -f1)
    log "Archive verified OK, size: $SIZE"
  else
    log "Archive verification FAILED"
    exit 2
  fi

  # Rotation
  mapfile -t old_archives < <(ls -1t "$BACKUP_ROOT"/backup_*.tar.gz 2>/dev/null | tail -n +$((KEEP_LAST+1)) || true)
  for f in "${old_archives[@]}"; do
    log "Deleting old archive: $f"
    rm -f -- "$f"
  done

  log "Backup completed ✅"
}

main "$@"
