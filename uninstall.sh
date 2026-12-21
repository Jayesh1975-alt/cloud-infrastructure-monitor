#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Please run: sudo bash uninstall.sh"
  exit 1
fi

systemctl disable --now cloud-monitor.timer 2>/dev/null || true
systemctl stop cloud-monitor.service 2>/dev/null || true

rm -f /etc/systemd/system/cloud-monitor.timer
rm -f /etc/systemd/system/cloud-monitor.service
systemctl daemon-reload
systemctl reset-failed

rm -rf /opt/cloud-infrastructure-monitor

echo "Project software and systemd units removed."
echo "Logs remain at /var/log/cloud-infrastructure-monitor for inspection."
echo "Remove the log directory manually only if you no longer need the records:"
echo "  sudo rm -rf /var/log/cloud-infrastructure-monitor"
