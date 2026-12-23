# AWS Extension — EC2 Monitoring

This folder contains the AWS-side configuration for extending the existing, tested Ubuntu monitoring lab to an EC2 instance.

> **Status: configuration prepared; AWS deployment and validation are not yet completed.** Do not describe CloudWatch metrics or log delivery as working until you have deployed this on your own EC2 instance and captured evidence.

## Target architecture

1. An Ubuntu EC2 instance runs Nginx and the existing Bash/systemd monitoring project.
2. An EC2 IAM instance role grants the CloudWatch Agent permission to publish metrics and logs. Do not place access keys on the instance.
3. The CloudWatch Agent publishes CPU, memory and root-disk metrics to the custom namespace `CloudInfrastructure/Monitor`.
4. The agent ships the project monitor log and Nginx error log to CloudWatch Logs.
5. CloudWatch alarms can be created after the metrics appear and thresholds have been chosen.

## Files

- `cloudwatch/amazon-cloudwatch-agent.json`: agent configuration for CPU, memory, disk and log collection.

## Deployment checklist

### 1. Prepare the EC2 instance

- Launch a supported Ubuntu LTS EC2 instance.
- Use a dedicated security group. Allow SSH (TCP 22) only from your current public IP; allow HTTP (TCP 80) only if you want the Nginx page publicly reachable.
- Attach an EC2 instance profile with the AWS-managed `CloudWatchAgentServerPolicy` policy.
- Keep the private key secure. Never commit it, credentials, account IDs or private IP details to this repository.

### 2. Install the existing Linux monitor

Follow the root README installation steps on the EC2 host. Confirm that the monitor runs locally and that the log exists:

```bash
sudo systemctl status cloud-monitor.timer
sudo systemctl start cloud-monitor.service
sudo tail -n 30 /var/log/cloud-infrastructure-monitor/monitor.log
```

### 3. Install the CloudWatch Agent on Ubuntu

For an Ubuntu x86_64 instance:

```bash
wget https://amazoncloudwatch-agent.s3.amazonaws.com/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb
sudo dpkg -i -E ./amazon-cloudwatch-agent.deb
```

For a different CPU architecture, use the matching official AWS package.

### 4. Install the agent configuration

From the repository root, copy the JSON file to the instance (or transfer it securely), then run:

```bash
sudo install -D -m 0644 aws/cloudwatch/amazon-cloudwatch-agent.json /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s
```

Check agent status and logs:

```bash
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status
sudo journalctl -u amazon-cloudwatch-agent --since "15 minutes ago"
```

### 5. Validate in AWS

In the AWS console, open CloudWatch:

- Metrics → All metrics → `CloudInfrastructure/Monitor`: verify CPU, memory and disk metrics for your instance.
- Logs → Log groups: verify `/cloud-infrastructure-monitor/ec2` and `/cloud-infrastructure-monitor/nginx`.
- Create alarms only after confirming the metrics are arriving. Record the alarm threshold and test evidence in the project documentation.

### 6. Test failure detection and recovery

On this test instance only:

```bash
sudo systemctl stop nginx
sudo systemctl start cloud-monitor.service
sudo systemctl status nginx
curl -I http://127.0.0.1
```

Confirm the recovery event appears in the local monitor log and then in the CloudWatch log group. Do not perform this test on production infrastructure.

## Cost and security precautions

- EC2, EBS, public IPv4 addresses, CloudWatch metrics, alarms and log ingestion/storage may incur charges. Check current AWS pricing for your selected region before creating resources.
- Set an AWS Budget and billing alert before deployment. A budget notification is not a hard spending cap.
- Use the smallest suitable instance, keep the lab running only while testing, and terminate the EC2 instance and delete unused resources afterward. Deleting an instance alone may not remove separately retained EBS volumes, snapshots, log groups or other resources.
- Restrict SSH to your own IP. Do not use `0.0.0.0/0` for SSH.
- Use an IAM instance role, least privilege and no long-lived access keys on the server.
