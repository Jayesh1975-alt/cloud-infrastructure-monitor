output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.monitor.id
}

output "public_ip" {
  description = "Public IPv4 address. Restrict SSH to your own IP."
  value       = aws_instance.monitor.public_ip
}

output "website_url" {
  description = "Nginx demo URL."
  value       = "http://${aws_instance.monitor.public_ip}"
}

output "s3_log_bucket" {
  description = "Private S3 bucket for monitor log archives."
  value       = aws_s3_bucket.logs.bucket
}

output "cloudwatch_alarm" {
  description = "CPU alarm name."
  value       = aws_cloudwatch_metric_alarm.cpu_high.alarm_name
}
