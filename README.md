# Cloud Infrastructure Monitoring & Automated Recovery

A practical infrastructure-operations portfolio project that starts with a tested Ubuntu/Linux monitoring and Nginx recovery implementation, then extends it with repeatable AWS infrastructure provisioning, CloudWatch observability and S3 log archiving.

> **Honest status:** The local Ubuntu/Linux implementation is completed and tested. The AWS Terraform, bootstrap and CloudWatch configuration are prepared in this repository, but AWS deployment and validation are still pending. AWS capabilities must not be presented as completed until the lab has been deployed and evidence has been captured.

## What this project demonstrates

- Linux administration: processes, services, systemd timers, permissions and logs.
- Bash automation: CPU, memory and disk checks, Nginx health checks and controlled service recovery.
- Networking: VPC, subnet, internet gateway, route table and security group design (AWS deployment pending).
- AWS: EC2, IAM instance profile, S3 log archive and CloudWatch metrics/logs/alarms (AWS deployment pending).
- Infrastructure as Code: Terraform configuration for repeatable lab provisioning.
- Operations mindset: failure simulation, recovery verification, log analysis and troubleshooting runbooks.

## Architecture

```mermaid
flowchart TB
  subgraph AWS["AWS account — planned lab deployment"]
    VPC[VPC + public subnet + routes]
    SG[Security group: restricted SSH / HTTP]
    EC2[Ubuntu EC2 + Nginx]
    MON[Bash monitor + systemd timer]
    IAM[IAM instance role]
    CW[CloudWatch Agent]
    CWM[CloudWatch metrics + CPU alarm]
    CWL[CloudWatch Logs]
    S3[Private S3 log archive]
    VPC --> EC2
    SG -. controls traffic .-> EC2
    EC2 --> MON
    MON --> CW
    IAM -. authorizes .-> CW
    CW --> CWM
    CW --> CWL
    MON --> S3
    IAM -. scoped PutObject .-> S3
  end
  LOCAL[Local Ubuntu validation] -->|existing tested implementation| MON
```

## Repository structure

```text
.
├── config/                         # Linux monitor thresholds and service config
├── scripts/                        # Bash health checks, recovery and monitoring
├── systemd/                        # systemd service and timer
├── install.sh / uninstall.sh       # Linux installation helpers
├── aws/
│   ├── README.md                   # AWS deployment, validation and cleanup guide
│   ├── cloudwatch/
│   │   └── amazon-cloudwatch-agent.json
│   ├── scripts/
│   │   └── archive-monitor-logs.sh
│   └── terraform/                  # VPC, EC2, IAM, S3, CloudWatch and bootstrap
├── docs/
│   └── operations-sql-lab.sql      # Optional SQLite incident-reporting exercise
└── .github/workflows/              # Automated syntax/config validation
```

## Local Linux implementation — tested

### Features

- Collects CPU, memory and root-filesystem disk usage.
- Checks the Nginx systemd service and a local HTTP endpoint.
- Attempts a controlled Nginx restart when the service is inactive.
- Writes timestamped events to `/var/log/cloud-infrastructure-monitor/monitor.log`.
- Runs periodically using a systemd timer.

### Run locally

Requirements: Ubuntu with systemd, Bash, curl, coreutils, procps and Nginx.

```bash
git clone https://github.com/Jayesh1975-alt/cloud-infrastructure-monitor.git
cd cloud-infrastructure-monitor
sudo bash install.sh
sudo systemctl status cloud-monitor.timer
sudo systemctl start cloud-monitor.service
sudo tail -n 30 /var/log/cloud-infrastructure-monitor/monitor.log
```

### Verified local test evidence

| Test | Result |
|---|---|
| CPU, memory and root-disk monitoring | Passed |
| Nginx service health check | Passed |
| Nginx failure detection | Passed |
| Automatic Nginx restart | Passed |
| HTTP response verification | Passed — HTTP 200 OK |
| Timestamped logging | Passed |
| systemd timer | Enabled and active |

The recovery test was performed on the local Ubuntu test machine by stopping Nginx, running the monitor, and verifying that Nginx restarted and returned HTTP 200 OK.

## AWS extension — prepared, deployment pending

The AWS lab is designed to demonstrate:

- **VPC/networking:** VPC, public subnet, internet gateway, route table and security group.
- **EC2/Linux:** Ubuntu instance bootstrapped with Nginx and the existing monitor.
- **IAM:** EC2 instance role for CloudWatch Agent and narrowly scoped S3 log uploads.
- **CloudWatch:** CPU/memory/disk metrics, application logs and EC2 CPU alarm.
- **S3:** private, encrypted bucket for periodic monitor-log archives.
- **Terraform:** repeatable infrastructure provisioning.

See **[AWS deployment guide](aws/README.md)** before provisioning. It includes prerequisites, commands, validation checks, troubleshooting and cleanup instructions.

## Quality checks

A GitHub Actions workflow checks Bash syntax, CloudWatch JSON syntax and Terraform formatting/validation on pushes and pull requests.

## Security notes

- The Linux systemd monitor runs as root because it must restart a system service. Review scripts before installing.
- AWS SSH ingress is restricted to the operator-provided CIDR. Do not use `0.0.0.0/0` for SSH.
- The EC2 instance uses an IAM role; do not store long-lived AWS keys on the server.
- The S3 archive bucket blocks public access and uses server-side encryption.
- Configure AWS billing alerts before creating resources. EC2, EBS, public IPv4, CloudWatch and S3 may incur charges.
- Destroy the lab after testing and verify no billable resources remain.

## Optional SQL exercise

`docs/operations-sql-lab.sql` contains a small SQLite exercise for grouping incidents, identifying unresolved incidents and calculating mean time to recovery. Its sample records are illustrative, not live AWS telemetry.

## Author

Jayesh Kamble

GitHub: [Jayesh1975-alt](https://github.com/Jayesh1975-alt)
