#!/usr/bin/env bash
set -euxo pipefail
exec > >(tee /var/log/cloud-infra-bootstrap.log | logger -t cloud-infra-bootstrap -s 2>/dev/console) 2>&1

LOG_BUCKET="__LOG_BUCKET__"
REGION="$(curl -fsS http://169.254.169.254/latest/meta-data/placement/region -H 'X-aws-ec2-metadata-token: '$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 21600'))"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y nginx curl git awscli
systemctl enable --now nginx

# Install the CloudWatch Agent package for x86_64 Ubuntu.
wget -q https://amazoncloudwatch-agent.s3.amazonaws.com/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb -O /tmp/amazon-cloudwatch-agent.deb
dpkg -i -E /tmp/amazon-cloudwatch-agent.deb

# Install the project's tested Linux monitor from the repository default branch.
git clone --depth 1 https://github.com/Jayesh1975-alt/cloud-infrastructure-monitor.git /opt/cloud-infrastructure-monitor-source
cd /opt/cloud-infrastructure-monitor-source
bash install.sh

# Configure CloudWatch Agent for system metrics and application logs.
install -D -m 0644 aws/cloudwatch/amazon-cloudwatch-agent.json /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json -s

# Periodically archive the monitor log to the private S3 bucket using the EC2 role.
cat >/usr/local/sbin/archive-monitor-log.sh <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
LOG_FILE="/var/log/cloud-infrastructure-monitor/monitor.log"
if [[ ! -s "$LOG_FILE" ]]; then
  exit 0
fi
TOKEN="$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 21600')"
INSTANCE_ID="$(curl -fsS http://169.254.169.254/latest/meta-data/instance-id -H "X-aws-ec2-metadata-token: $TOKEN")"
REGION="$(curl -fsS http://169.254.169.254/latest/meta-data/placement/region -H "X-aws-ec2-metadata-token: $TOKEN")"
STAMP="$(date -u +%Y/%m/%d/monitor-%Y%m%dT%H%M%SZ.log)"
aws s3 cp "$LOG_FILE" "s3://__LOG_BUCKET__/monitor-logs/$INSTANCE_ID/$STAMP" --region "$REGION" --only-show-errors
SCRIPT
sed -i "s|__LOG_BUCKET__|$LOG_BUCKET|g" /usr/local/sbin/archive-monitor-log.sh
chmod 0750 /usr/local/sbin/archive-monitor-log.sh
cat >/etc/cron.d/cloud-infra-log-archive <<'CRON'
*/15 * * * * root /usr/local/sbin/archive-monitor-log.sh
CRON
chmod 0644 /etc/cron.d/cloud-infra-log-archive

# Run the monitor once so the log file exists for the CloudWatch Agent.
systemctl start cloud-monitor.service
