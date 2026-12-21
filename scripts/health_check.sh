#!/usr/bin/env bash
set -u

CONFIG_FILE="${CONFIG_FILE:-/opt/cloud-infrastructure-monitor/config/monitor.conf}"

if [[ ! -r "$CONFIG_FILE" ]]; then
  echo "ERROR: Cannot read config file: $CONFIG_FILE"
  exit 2
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

: "${CPU_THRESHOLD:=80}"
: "${MEMORY_THRESHOLD:=85}"
: "${DISK_THRESHOLD:=85}"

for value in "$CPU_THRESHOLD" "$MEMORY_THRESHOLD" "$DISK_THRESHOLD"; do
  if ! [[ "$value" =~ ^[0-9]+$ ]] || (( value > 100 )); then
    echo "ERROR: Thresholds must be whole numbers from 0 to 100."
    exit 2
  fi
done

get_cpu_usage() {
  local user nice system idle iowait irq softirq steal total idle_total
  local total_1 idle_1 total_2 idle_2

  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  total_1=$((user + nice + system + idle + iowait + irq + softirq + steal))
  idle_1=$((idle + iowait))

  sleep 1

  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  total_2=$((user + nice + system + idle + iowait + irq + softirq + steal))
  idle_2=$((idle + iowait))

  local total_delta=$((total_2 - total_1))
  local idle_delta=$((idle_2 - idle_1))

  if (( total_delta <= 0 )); then
    echo 0
  else
    echo $(((100 * (total_delta - idle_delta)) / total_delta))
  fi
}

cpu_usage="$(get_cpu_usage)"
memory_usage="$(free | awk '/Mem:/ { if ($2 > 0) printf "%d", ($3 * 100) / $2; else print 0 }')"
disk_usage="$(df -P / | awk 'NR==2 {gsub(/%/, "", $5); print $5}')"

for metric in "$cpu_usage" "$memory_usage" "$disk_usage"; do
  if ! [[ "$metric" =~ ^[0-9]+$ ]]; then
    echo "ERROR: Failed to read a system metric."
    exit 2
  fi
done

echo "CPU usage: ${cpu_usage}%"
echo "Memory usage: ${memory_usage}%"
echo "Root disk usage: ${disk_usage}%"

warning=0

if (( cpu_usage >= CPU_THRESHOLD )); then
  echo "WARNING: CPU usage is at or above ${CPU_THRESHOLD}%."
  warning=1
fi

if (( memory_usage >= MEMORY_THRESHOLD )); then
  echo "WARNING: Memory usage is at or above ${MEMORY_THRESHOLD}%."
  warning=1
fi

if (( disk_usage >= DISK_THRESHOLD )); then
  echo "WARNING: Root disk usage is at or above ${DISK_THRESHOLD}%."
  warning=1
fi

if (( warning == 1 )); then
  exit 1
fi

echo "OK: All resource metrics are below configured thresholds."
exit 0
