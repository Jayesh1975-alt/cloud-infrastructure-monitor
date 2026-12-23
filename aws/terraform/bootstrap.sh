#!/usr/bin/env bash
set -euo pipefail
exec > >(tee /var/log/cloud-infra-bootstrap.log | logger -t cloud-infra-bootstrap -s 2>/dev/console) 2>&1

LOG_BUCKET="__LOG_BUCKET__"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y nginx curl git awscli
systemctl enable --now nginx

# Install the CloudWatch Agent package for the x86_64 Ubuntu AMI selected by Terraform.
wget -q https://amazoncloudwatch-agent.s3.amazonaws.com/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb -O /tmp/amazon-cloudwatch-agent.deb
dpkg -i -E /tmp/amazon-cloudwatch-agent.deb

# Install the project's Linux monitor from the repository default branch.
git clone --depth 1 https://github.com/Jayesh1975-alt/cloud-infrastructure-monitor.git /opt/cloud-infrastructure-monitor-source
cd /opt/cloud-infrastructure-monitor-source
bash install.sh

# Configure CloudWatch Agent for system metrics and application logs.
install -D -m 0644 aws/cloudwatch/amazon-cloudwatch-agent.json /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json -s

# Install the reusable S3 log archive script and schedule it every 15 minutes.
install -m 0750 aws/scripts/archive-monitor-logs.sh /usr/local/sbin/archive-monitor-logs.sh
cat >/etc/cron.d/cloud-infra-log-archive <<CRON
*/15 * * * * root LOG_BUCKET="$LOG_BUCKET" /usr/local/sbin/archive-monitor-logs.sh
CRON
chmod 0644 /etc/cron.d/cloud-infra-log-archive

# Create the first log entry for the CloudWatch Agent.
systemctl start cloud-monitor.service
