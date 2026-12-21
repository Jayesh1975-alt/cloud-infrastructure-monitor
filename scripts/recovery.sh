#!/usr/bin/env bash
set -u

CONFIG_FILE="${CONFIG_FILE:-/opt/cloud-infrastructure-monitor/config/monitor.conf}"

if [[ ! -r "$CONFIG_FILE" ]]; then
  echo "ERROR: Cannot read config file: $CONFIG_FILE"
  exit 2
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"
: "${SERVICE_NAME:=nginx}"

if [[ $EUID -ne 0 ]]; then
  echo "ERROR: recovery.sh must run as root to manage system services."
  exit 2
fi

if ! command -v systemctl >/dev/null 2>&1; then
  echo "ERROR: systemctl is not available."
  exit 2
fi

if ! systemctl list-unit-files --type=service --no-legend "$SERVICE_NAME.service" | grep -q "$SERVICE_NAME.service"; then
  echo "ERROR: Service unit not found: $SERVICE_NAME.service"
  exit 2
fi

if systemctl is-active --quiet "$SERVICE_NAME"; then
  echo "OK: $SERVICE_NAME is active. No recovery action needed."
  exit 0
fi

echo "WARNING: $SERVICE_NAME is inactive. Attempting restart."

if systemctl restart "$SERVICE_NAME"; then
  sleep 2
  if systemctl is-active --quiet "$SERVICE_NAME"; then
    echo "RECOVERY: $SERVICE_NAME restarted and is active."
    exit 0
  fi
fi

echo "ERROR: Restart attempt failed; $SERVICE_NAME is still inactive."
exit 1
