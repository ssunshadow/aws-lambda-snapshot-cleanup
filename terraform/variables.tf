variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "snapshot-cleanup"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnet_cidr" {
  description = "CIDR block for private subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "snapshot_age_days" {
  description = "Number of days after which snapshots should be deleted"
  type        = number
  default     = 365
}

variable "schedule_expression" {
  description = "CloudWatch Events schedule expression (e.g., rate(1 day) or cron(0 2 * * ? *))"
  type        = string
  default     = "rate(1 day)"
}
