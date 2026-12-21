# Cloud Infrastructure Monitoring & Automated Recovery Lab

A hands-on Linux infrastructure project that checks server health, monitors an Nginx service, records results, and attempts controlled recovery when Nginx is unavailable.

> **Project status:** Initial Linux implementation. AWS EC2 deployment, CloudWatch integration, alerting, and test evidence are future milestones—not completed features.

## What it does

- Collects CPU, memory, and root-filesystem disk usage.
- Checks whether the configured systemd service (Nginx by default) is active.
- Checks a local HTTP endpoint with curl.
- Attempts to restart the monitored service when it is inactive.
- Writes timestamped events to a log file.
- Can run periodically through a systemd timer.

## Architecture

```text
systemd timer (every minute)
          |
          v
monitor.service (runs as root)
          |
          v
     monitor.sh
       |     |
       |     +--> HTTP check (curl)
       +--------> health_check.sh
       |             |
       |             +--> CPU / memory / disk
       |
       +--------> recovery.sh
                     |
                     +--> systemctl status
                     +--> restart if inactive
                     +--> verify recovery
          |
          v
/var/log/cloud-infrastructure-monitor/monitor.log
```

## Requirements

- Ubuntu Linux with systemd
- Bash
- curl
- coreutils, procps, util-linux
- systemd
- Nginx for the default service and HTTP check

## Quick start

Clone the repository:

```bash
git clone https://github.com/Jayesh1975-alt/cloud-infrastructure-monitor.git
cd cloud-infrastructure-monitor
```

Review the configuration before installing:

```bash
nano config/monitor.conf
```

Install the project and enable the timer:

```bash
sudo bash install.sh
```

Check the timer and service:

```bash
systemctl status cloud-monitor.timer
sudo systemctl start cloud-monitor.service
sudo systemctl status cloud-monitor.service
```

View logs:

```bash
sudo tail -f /var/log/cloud-infrastructure-monitor/monitor.log
```

## Configuration

Edit `config/monitor.conf` before installation.

| Setting | Default | Meaning |
|---|---:|---|
| CPU_THRESHOLD | 80 | Alert threshold in percent |
| MEMORY_THRESHOLD | 85 | Alert threshold in percent |
| DISK_THRESHOLD | 85 | Alert threshold in percent |
| SERVICE_NAME | nginx | systemd service to monitor |
| CHECK_URL | http://127.0.0.1 | Local HTTP endpoint |

Thresholds generate warning log entries; they do not automatically reboot the server or kill processes.

## Test the recovery workflow

On a test machine where it is safe to stop Nginx:

```bash
sudo systemctl stop nginx
sudo systemctl start cloud-monitor.service
sudo systemctl status nginx
curl -I http://127.0.0.1
```

Expected result: the monitor detects that Nginx is inactive, attempts to restart it, and records the outcome. Confirm this in the log. Do not run this test on a production server.

Test the HTTP check separately:

```bash
curl -I http://127.0.0.1
```

## Project layout

```text
cloud-infrastructure-monitor/
├── config/
│   └── monitor.conf
├── scripts/
│   ├── health_check.sh
│   ├── recovery.sh
│   ├── monitor.sh
│   └── system_report.sh
├── systemd/
│   ├── cloud-monitor.service
│   └── cloud-monitor.timer
├── install.sh
├── uninstall.sh
├── .gitignore
└── README.md
```

## Security and operational notes

- The systemd service runs as root because restarting a system service requires elevated privileges.
- The installer copies the project to `/opt/cloud-infrastructure-monitor` and makes that copy root-owned, so an ordinary user cannot silently modify scripts that execute as root.
- Review scripts and configuration before running them with sudo.
- The monitor only restarts the configured service when systemd reports it inactive. It does not restart a service merely because a CPU or memory threshold is crossed.
- This is a learning project, not a production monitoring or incident-management platform.

## Roadmap

- [x] Linux resource checks using Bash
- [x] Nginx service and HTTP health checks
- [x] Controlled service restart attempt
- [x] Timestamped logging
- [x] systemd timer-based execution
- [ ] Add repeatable test evidence and sample incident logs
- [ ] Deploy on an AWS EC2 test instance
- [ ] Add CloudWatch metrics and alarms
- [ ] Document AWS cost controls and teardown

## Author

Jayesh Kamble

This repository is a practical learning project focused on Linux administration, service reliability, Bash automation, and cloud infrastructure fundamentals.
