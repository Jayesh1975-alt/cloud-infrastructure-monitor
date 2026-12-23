# AWS Infrastructure Extension

This extends the locally tested Linux monitoring project into an AWS lab. It provisions a small Ubuntu EC2 environment with a custom VPC, public subnet, internet gateway, route table, restricted SSH security group, IAM instance role, CloudWatch monitoring and a private S3 log archive.

> **Implementation status:** Terraform and bootstrap automation are prepared in this repository. The AWS environment has not yet been deployed or validated. Do not claim EC2, CloudWatch, IAM or S3 integration as completed until you run the lab and capture your own evidence.

## Architecture

```mermaid
flowchart TB
  Internet((Internet)) --> IGW[Internet Gateway]
  IGW --> RT[Public Route Table]
  RT --> Subnet[Public Subnet: 10.40.1.0/24]
  Subnet --> EC2[Ubuntu EC2]
  SG[Security Group: SSH from your IP, HTTP public] -. protects .-> EC2
  EC2 --> Nginx[Nginx]
  EC2 --> Monitor[Bash + systemd monitor]
  Monitor --> CW[CloudWatch Agent]
  CW --> Metrics[CloudWatch metrics and alarms]
  CW --> Logs[CloudWatch Logs]
  Monitor --> S3[Private S3 log archive]
  Role[IAM EC2 instance role] -. least-privilege access .-> CW
  Role -. PutObject to monitor-logs prefix .-> S3
```

## AWS services and job-description mapping

| Job requirement | Project implementation |
|---|---|
| EC2 | Ubuntu web/monitoring host |
| VPC and networking | VPC, public subnet, internet gateway, route table |
| Security Groups | SSH restricted to operator CIDR; HTTP for demo |
| IAM | EC2 instance role; CloudWatch Agent policy; S3 upload limited to project prefix |
| CloudWatch | Agent metrics/log collection and EC2 CPU alarm |
| S3 | Private, encrypted bucket for archived monitor logs |
| Linux | Ubuntu, Nginx, systemd, journal/log troubleshooting |
| Bash | Health monitoring, recovery and S3 log archive script |
| SQL | Optional SQLite incident-reporting exercise in `docs/operations-sql-lab.sql` |
| Terraform | Repeatable infrastructure provisioning |

## Prerequisites

- An AWS account with billing alerts/Budget configured.
- Terraform 1.6+ and AWS CLI v2 installed locally.
- AWS credentials configured locally using an approved profile or environment-based authentication. Never commit credentials.
- An existing EC2 key pair in the selected AWS region.
- Your current public IPv4 address in CIDR notation (usually `x.x.x.x/32`).

## Deploy

From the repository root:

```bash
cd aws/terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and replace the SSH CIDR and key pair name. Do not commit this file.

Review the plan before creating resources:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

The apply operation creates billable AWS resources. Read the plan carefully before approving it. The default region is `ap-south-1`; change it if needed.

After apply, note the outputs:

```bash
terraform output
```

Open the Nginx demo using `website_url`. Connect with SSH using the matching private key and the `public_ip` output. The bootstrap process installs Nginx, installs the existing Linux monitor, configures the CloudWatch Agent and schedules monitor-log uploads to S3.

## Validate each requirement

### EC2, Linux and Nginx

```bash
sudo systemctl status nginx
sudo systemctl status cloud-monitor.timer
sudo systemctl start cloud-monitor.service
sudo tail -n 30 /var/log/cloud-infrastructure-monitor/monitor.log
curl -I http://127.0.0.1
```

### CloudWatch

- Open CloudWatch → Metrics → `CloudInfrastructure/Monitor` and verify CPU, memory and disk metrics.
- Open CloudWatch → Log groups and verify `/cloud-infrastructure-monitor/ec2` and `/cloud-infrastructure-monitor/nginx`.
- Verify the `cloud-infra-monitor-cpu-high` alarm (actual name includes the configured project prefix).
- Inspect the CloudWatch Agent status:

```bash
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status
sudo journalctl -u amazon-cloudwatch-agent --since "30 minutes ago"
```

### IAM and S3

```bash
sudo env LOG_BUCKET="<bucket-name-from-local-terraform-output>" /usr/local/sbin/archive-monitor-logs.sh
```

The bootstrap also schedules this upload every 15 minutes. For a manual test, first run `terraform output -raw s3_log_bucket` on your own computer, then pass that bucket name in the command above while connected to EC2. Verify the object appears under the bucket's `monitor-logs/` prefix. The instance role should not have general S3 access; it is scoped to uploading objects under this project's prefix.

### Recovery test

On this disposable lab instance only:

```bash
sudo systemctl stop nginx
sudo systemctl start cloud-monitor.service
sudo systemctl is-active nginx
curl -I http://127.0.0.1
sudo tail -n 30 /var/log/cloud-infrastructure-monitor/monitor.log
```

Expected: the monitor records the inactive service, attempts a restart, confirms Nginx is active and verifies the HTTP endpoint. Confirm the log event reaches CloudWatch Logs.

## Troubleshooting checklist

- **SSH timeout:** verify the instance is running, the key pair is correct, and the security group's SSH CIDR matches your current public IP.
- **Website unreachable:** check Nginx status, the instance public IP, security group TCP 80 and the subnet route to the internet gateway.
- **No CloudWatch metrics/logs:** check instance role attachment, agent status, agent logs, log-group names and outbound connectivity.
- **S3 upload denied:** confirm the instance role policy and bucket name; use the EC2 role rather than local access keys.
- **User data incomplete:** inspect `/var/log/cloud-init-output.log` and `/var/log/cloud-infra-bootstrap.log`.

## Cost, security and cleanup

- EC2 compute, EBS storage, public IPv4, CloudWatch custom metrics/log ingestion and other services may incur charges. Check current pricing for your region before applying.
- A Budget is an alert, not a hard spending cap. Do not leave resources running unattended.
- SSH is restricted by Terraform validation to a specific CIDR; never widen it to `0.0.0.0/0`.
- HTTP is open to the internet for the Nginx demonstration. Do not put private content on this host.
- The S3 bucket blocks public access and uses server-side encryption. The EC2 role can upload only to the `monitor-logs/*` prefix.
- IMDSv2 is required. No access keys are stored on the EC2 instance.
- When finished, destroy the lab:

```bash
terraform destroy
```

Check the AWS console afterwards for any separately retained resources or log groups. The S3 bucket is configured for lab cleanup and its contents will be deleted when Terraform destroys it.

## Evidence to add before calling this AWS project complete

Capture your own screenshots (redact account IDs, public IPs and personal details) showing:
1. EC2 instance and attached IAM instance profile.
2. VPC, subnet, route table and security group.
3. Nginx page and successful SSH/systemctl checks.
4. CloudWatch CPU, memory and disk metrics.
5. CloudWatch log streams and CPU alarm.
6. S3 object under `monitor-logs/`.
7. Nginx failure/recovery log and successful HTTP response.

Do not mark a feature as complete until the relevant test has passed. This is a learning portfolio lab, not a production-ready reference architecture.
