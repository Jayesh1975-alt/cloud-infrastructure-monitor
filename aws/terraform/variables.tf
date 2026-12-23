variable "aws_region" {
  description = "AWS region for the lab."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Short resource name prefix."
  type        = string
  default     = "cloud-infra-monitor"
}

variable "ssh_allowed_cidr" {
  description = "Your public IPv4 CIDR for SSH, e.g. 203.0.113.10/32. Never use 0.0.0.0/0."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_allowed_cidr)) && endswith(var.ssh_allowed_cidr, "/32")
    error_message = "Set ssh_allowed_cidr to your own public IPv4 address with a /32 mask. SSH must not be exposed to a wider CIDR."
  }
}

variable "key_pair_name" {
  description = "Existing EC2 key pair name in the selected region."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type. Check current regional pricing and free-tier eligibility."
  type        = string
  default     = "t3.micro"
}
