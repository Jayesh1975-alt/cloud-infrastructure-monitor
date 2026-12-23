#!/usr/bin/env bash
set -euo pipefail

# Archive the current monitor log to S3 using the EC2 instance role.
# Required environment: LOG_BUCKET. The instance must have an IAM role
# scoped to s3:PutObject on s3://<bucket>/monitor-logs/*.

LOG_BUCKET="${LOG_BUCKET:?Set LOG_BUCKET to the private project log bucket}"
LOG_FILE="${LOG_FILE:-/var/log/cloud-infrastructure-monitor/monitor.log}"

if [[ ! -s "$LOG_FILE" ]]; then
  echo "No monitor log found at $LOG_FILE; nothing to upload."
  exit 0
fi

TOKEN="$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 21600')"
INSTANCE_ID="$(curl -fsS http://169.254.169.254/latest/meta-data/instance-id -H "X-aws-ec2-metadata-token: $TOKEN")"
REGION="$(curl -fsS http://169.254.169.254/latest/meta-data/placement/region -H "X-aws-ec2-metadata-token: $TOKEN")"
STAMP="$(date -u +%Y/%m/%d/monitor-%Y%m%dT%H%M%SZ.log)"

aws s3 cp "$LOG_FILE" "s3://$LOG_BUCKET/monitor-logs/$INSTANCE_ID/$STAMP" --region "$REGION" --only-show-errors
echo "Uploaded monitor log archive to s3://$LOG_BUCKET/monitor-logs/$INSTANCE_ID/$STAMP"
