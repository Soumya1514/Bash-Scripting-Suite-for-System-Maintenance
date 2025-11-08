#!/usr/bin/env bash
set -Eeuo pipefail

# Paths
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
LOG_DIR="$ROOT/logs"

backup(){ "$ROOT/scripts/backup.sh"; }
update(){ "$ROOT/scripts/update.sh"; }
monitor(){ "$ROOT/scripts/monitor.sh"; }

pause(){ read -rp "Press Enter to continue..."; }

show_menu(){
  clear
  echo "==============================="
  echo "  Maintenance Suite (WSL)"
  echo "==============================="
  echo "1) Run Backup"
  echo "2) System Update & Clean"
  echo "3) Scan Logs"
  echo "4) Run All (1→2→3)"
  echo "5) Show Logs Folder"
  echo "0) Exit"
  echo
}

open_logs(){
  # Open Windows Explorer to the logs directory
  /mnt/c/Windows/explorer.exe "$(wslpath -w "$LOG_DIR")" >/dev/null 2>&1 || true
}

run_all(){
  backup
  update
  monitor
}

main(){
  mkdir -p "$LOG_DIR"
  while true; do
    show_menu
    read -rp "Choose an option: " opt
    case "$opt" in
      1) backup; pause;;
      2) update; pause;;
      3) monitor; pause;;
      4) run_all; pause;;
      5) open_logs;;
      0) exit 0;;
      *) echo "Invalid choice"; sleep 1;;
    esac
  done
}

main "$@"
