# Cloud Infrastructure Monitoring & Automated Recovery Lab

A hands-on Linux infrastructure project that checks server health, monitors an Nginx service, records results, and attempts controlled recovery when Nginx is unavailable.

> **Project status: Linux implementation completed and tested on Ubuntu. CPU, memory and disk monitoring, Nginx health checks, automated service recovery, timestamped logging, HTTP verification and systemd timer execution have been validated. AWS EC2 and CloudWatch integration remain planned enhancements.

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
## Validation Results

The project was tested on Ubuntu Linux.

| Test | Result |
|---|---|
| CPU monitoring | Passed |
| Memory monitoring | Passed |
| Root disk monitoring | Passed |
| Nginx service health check | Passed |
| Nginx failure detection | Passed |
| Automated Nginx recovery | Passed |
| HTTP response verification | Passed (`HTTP 200 OK`) |
| Timestamped logging | Passed |
| systemd timer | Enabled and active |

### Sample recovery log

```text
WARNING: nginx is inactive. Attempting restart.
RECOVERY: nginx restarted and is active.
HTTP check passed: http://127.0.0.1
```

The recovery test was performed by deliberately stopping Nginx on the local Ubuntu test machine. The monitoring service detected the failure, restarted Nginx and verified HTTP availability.
## Security and operational notes

- The systemd service runs as root because restarting a system service requires elevated privileges.
- The installer copies the project to `/opt/cloud-infrastructure-monitor` and makes that copy root-owned, so an ordinary user cannot silently modify scripts that execute as root.
- Review scripts and configuration before running them with sudo.
- The monitor only restarts the configured service when systemd reports it inactive. It does not restart a service merely because a CPU or memory threshold is crossed.
- This is a learning project, not a production monitoring or incident-management platform.



## AWS Extension

The repository now includes an AWS extension guide and a CloudWatch Agent configuration under `aws/`. These files are a deployment starting point, not proof of a completed AWS deployment. The Linux implementation above is the part that has been tested; EC2 deployment, CloudWatch metric delivery, log shipping and alarms must still be configured and validated in an AWS account.

See [`aws/README.md`](aws/README.md) for the deployment checklist and [`aws/cloudwatch/amazon-cloudwatch-agent.json`](aws/cloudwatch/amazon-cloudwatch-agent.json) for the agent configuration.

## Author

Jayesh Kamble

This repository is a practical learning project focused on Linux administration, service reliability, Bash automation, and cloud infrastructure fundamentals.
