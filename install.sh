#!/usr/bin/env bash
set -euo pipefail

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/cloud-infrastructure-monitor"
SERVICE_NAME="cloud-monitor"

if [[ $EUID -ne 0 ]]; then
  echo "Please run: sudo bash install.sh"
  exit 1
fi

for command_name in bash systemctl curl free df awk; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "Missing required command: $command_name"
    exit 1
  fi
done

if ! command -v nginx >/dev/null 2>&1; then
  echo "Nginx is not installed. Install it with: sudo apt update && sudo apt install nginx curl -y"
  exit 1
fi

if [[ ! -f "$SOURCE_DIR/config/monitor.conf" || ! -f "$SOURCE_DIR/scripts/monitor.sh" ]]; then
  echo "Run this installer from the project root directory."
  exit 1
fi

systemctl disable --now "$SERVICE_NAME.timer" 2>/dev/null || true

install -d -o root -g root -m 0755 "$INSTALL_DIR"
cp -a "$SOURCE_DIR/config" "$SOURCE_DIR/scripts" "$SOURCE_DIR/systemd" "$INSTALL_DIR/"
chown -R root:root "$INSTALL_DIR"
find "$INSTALL_DIR/scripts" -type f -name '*.sh' -exec chmod 0755 {} \;
chmod 0644 "$INSTALL_DIR/config/monitor.conf"
chmod 0644 "$INSTALL_DIR/systemd/"*

install -d -o root -g root -m 0750 /var/log/cloud-infrastructure-monitor
touch /var/log/cloud-infrastructure-monitor/monitor.log
chown root:root /var/log/cloud-infrastructure-monitor/monitor.log
chmod 0640 /var/log/cloud-infrastructure-monitor/monitor.log

install -m 0644 "$INSTALL_DIR/systemd/cloud-monitor.service" /etc/systemd/system/cloud-monitor.service
install -m 0644 "$INSTALL_DIR/systemd/cloud-monitor.timer" /etc/systemd/system/cloud-monitor.timer

systemctl daemon-reload
systemctl enable --now cloud-monitor.timer

echo
echo "Installation complete."
echo "Timer status: systemctl status cloud-monitor.timer"
echo "Run once:     sudo systemctl start cloud-monitor.service"
echo "View logs:    sudo tail -f /var/log/cloud-infrastructure-monitor/monitor.log"
