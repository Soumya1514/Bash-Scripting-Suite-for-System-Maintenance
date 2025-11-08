#!/usr/bin/env bash
set -Eeuo pipefail

LOG_FILE="$HOME/maintenance/logs/monitor.log"
ALERT_FILE="$HOME/maintenance/logs/alerts.txt"
PATTERNS=("error" "failed password" "segfault" "unauthorized" "critical")
LOG_SOURCES=("/var/log/syslog" "/var/log/auth.log" "$HOME/maintenance/logs/backup.log" "$HOME/maintenance/logs/update.log")

log(){ echo "[$(date +'%F %T')] $*" | tee -a "$LOG_FILE"; }
trap 'log "ERROR: line $LINENO exit=$?"' ERR

# Optional Windows toast via PowerShell (works from WSL)
toast(){
  local msg="$1"
  /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command \
  "[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > \$null; \
   \$template = [Windows.UI.Notifications.ToastTemplateType]::ToastText02; \
   \$xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent(\$template); \
   (\$xml.GetElementsByTagName('text'))[0].AppendChild(\$xml.CreateTextNode('Maintenance Alert')) > \$null; \
   (\$xml.GetElementsByTagName('text'))[1].AppendChild(\$xml.CreateTextNode('$msg')) > \$null; \
   \$toast = [Windows.UI.Notifications.ToastNotification]::new(\$xml); \
   [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('WSL').Show(\$toast);" \
  >/dev/null 2>&1 || true
}

scan_logs(){
  : > "$ALERT_FILE"   # truncate
  local hits=0
  for file in "${LOG_SOURCES[@]}"; do
    [[ -r "$file" ]] || continue
    for p in "${PATTERNS[@]}"; do
      # case-insensitive search of last 2000 lines to keep it light
      if tail -n 2000 "$file" | grep -i -E "$p" >>"$ALERT_FILE"; then
        ((hits++)) || true
      fi
    done
  done

  if [[ -s "$ALERT_FILE" ]]; then
    log "ALERTS found ($hits patterns). See $ALERT_FILE"
    toast "Log alerts detected. Check alerts.txt"
  else
    log "No alerts found"
  fi
}

main(){ log "Starting log scan"; scan_logs; log "Log scan complete ✅"; }
main "$@"
