#!/usr/bin/env bash
set -u

PROJECT_DIR="${PROJECT_DIR:-/opt/cloud-infrastructure-monitor}"
CONFIG_FILE="$PROJECT_DIR/config/monitor.conf"
LOG_DIR="/var/log/cloud-infrastructure-monitor"
LOG_FILE="$LOG_DIR/monitor.log"

if [[ $EUID -ne 0 ]]; then
  echo "ERROR: Run through the cloud-monitor systemd service or with sudo."
  exit 2
fi

mkdir -p "$LOG_DIR"
touch "$LOG_FILE"
chmod 750 "$LOG_DIR"
chmod 640 "$LOG_FILE"

if [[ ! -r "$CONFIG_FILE" ]]; then
  echo "ERROR: Missing configuration: $CONFIG_FILE" | tee -a "$LOG_FILE"
  exit 2
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"
: "${SERVICE_NAME:=nginx}"
: "${CHECK_URL:=http://127.0.0.1}"

log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG_FILE"
}

log "===== Monitoring cycle started ====="

if output="$(bash "$PROJECT_DIR/scripts/health_check.sh" 2>&1)"; then
  while IFS= read -r line; do log "$line"; done <<< "$output"
else
  status=$?
  while IFS= read -r line; do log "$line"; done <<< "$output"
  log "Resource health check returned status $status."
fi

if output="$(bash "$PROJECT_DIR/scripts/recovery.sh" 2>&1)"; then
  while IFS= read -r line; do log "$line"; done <<< "$output"
else
  status=$?
  while IFS= read -r line; do log "$line"; done <<< "$output"
  log "Service recovery returned status $status."
fi

if command -v curl >/dev/null 2>&1; then
  if curl --silent --show-error --fail --max-time 5 "$CHECK_URL" >/dev/null 2>&1; then
    log "HTTP check passed: $CHECK_URL"
  else
    log "WARNING: HTTP check failed: $CHECK_URL"
  fi
else
  log "WARNING: curl is not installed; skipping HTTP check."
fi

log "===== Monitoring cycle finished ====="
