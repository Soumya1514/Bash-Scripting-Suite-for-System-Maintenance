#!/usr/bin/env bash
set -Eeuo pipefail

LOG_FILE="$HOME/maintenance/logs/update.log"
log(){ echo "[$(date +'%F %T')] $*" | tee -a "$LOG_FILE"; }
trap 'log "ERROR: line $LINENO exit=$?"' ERR

# Optional: basic network check
check_net(){ ping -c1 1.1.1.1 >/dev/null 2>&1 || { log "No network. Abort."; exit 1; }; }

main(){
  log "Starting system update"
  check_net
  sudo apt-get update        | tee -a "$LOG_FILE"
  sudo apt-get -y upgrade    | tee -a "$LOG_FILE"
  sudo apt-get -y autoremove | tee -a "$LOG_FILE"
  sudo apt-get -y autoclean  | tee -a "$LOG_FILE"
  log "System update completed ✅"
}

main "$@"
