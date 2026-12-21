variable "aws_region" {
  description = "AWS region to deploy into. Defaults to Singapore."
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Short project name used as a prefix for resource names."
  type        = string
  default     = "secure-infra"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,30}$", var.project_name))
    error_message = "project_name must be lowercase letters, digits and hyphens, 3-31 chars."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block."
  }
}

variable "availability_zones" {
  description = "Two AZs for public/private subnet pairs."
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]

  validation {
    condition     = length(var.availability_zones) == 2
    error_message = "Provide exactly two availability zones."
  }
}

variable "allowed_https_cidrs" {
  description = <<-EOT
    CIDRs allowed to reach the (optional) public HTTPS entry point.
    Secure by default: a documentation-only /32 placeholder, so nothing
    real can connect until the operator sets their own CIDR. Set to
    ["0.0.0.0/0"] only for a genuinely public website, after review.
  EOT
  type        = list(string)
  default     = ["203.0.113.10/32"]
}

variable "enable_nat_gateway" {
  description = <<-EOT
    Create a NAT gateway so private subnets can reach the internet for
    patching. OFF by default because NAT gateways are billed hourly plus
    per-GB. With NAT off, use SSM / VPC endpoints / a patching window.
  EOT
  type        = bool
  default     = false
}

variable "instance_type" {
  description = "EC2 instance type for the private app instance."
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = <<-EOT
    Optional explicit AMI ID. When empty, the latest Amazon Linux 2023
    x86_64 AMI is looked up at plan time.
  EOT
  type        = string
  default     = ""
}

variable "app_port" {
  description = "Port the app instance listens on (reachable only from the entry SG)."
  type        = number
  default     = 8080

  validation {
    condition     = var.app_port >= 1024 && var.app_port <= 65535
    error_message = "app_port must be an unprivileged port (1024-65535)."
  }
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for app and flow logs."
  type        = number
  default     = 14
}

variable "alarm_email" {
  description = "Optional email for CloudWatch alarm SNS notifications. Empty = no SNS subscription."
  type        = string
  default     = ""
}
