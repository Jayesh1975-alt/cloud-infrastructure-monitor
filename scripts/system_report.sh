#!/usr/bin/env bash
set -u

echo "===== SYSTEM REPORT ====="
echo "Hostname: $(hostname)"
echo "Date: $(date)"
echo
echo "----- Uptime -----"
uptime
echo
echo "----- Memory -----"
free -h
echo
echo "----- Disk -----"
df -h /
echo
echo "----- CPU information -----"
if command -v lscpu >/dev/null 2>&1; then
  lscpu | grep -E '^(Model name|CPU\(s\)):' || true
else
  echo "lscpu not installed"
fi
echo
echo "----- Monitored service -----"
CONFIG_FILE="${CONFIG_FILE:-/opt/cloud-infrastructure-monitor/config/monitor.conf}"
if [[ -r "$CONFIG_FILE" ]]; then
  # shellcheck source=/dev/null
  source "$CONFIG_FILE"
  : "${SERVICE_NAME:=nginx}"
  systemctl status "$SERVICE_NAME" --no-pager || true
else
  echo "Configuration not found: $CONFIG_FILE"
fi
echo "===== END REPORT ====="
