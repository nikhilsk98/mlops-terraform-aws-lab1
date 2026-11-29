variable "aws_region" {
  description = "AWS region to deploy all resources into."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Named AWS CLI profile to use. Leave null to fall back to env vars / the default credential chain."
  type        = string
  default     = null
}

variable "project_name" {
  description = "Short project name, used as a prefix for resource names and in the Project tag."
  type        = string
  default     = "mlops-tf-lab1"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,24}$", var.project_name))
    error_message = "project_name must be 3-24 chars of lowercase letters, digits, or hyphens (it is reused in the S3 bucket name)."
  }
}

variable "instance_type" {
  description = "EC2 instance type. Restricted to free-tier eligible types."
  type        = string
  default     = "t2.micro"

  validation {
    condition     = contains(["t2.micro", "t3.micro"], var.instance_type)
    error_message = "Only free-tier eligible instance types (t2.micro, t3.micro) are allowed."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for the lab VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "subnet_cidr" {
  description = "CIDR block for the public subnet. Must sit inside vpc_cidr."
  type        = string
  default     = "10.0.1.0/24"
}

variable "owner" {
  description = "Value for the Owner tag on every resource."
  type        = string
  default     = "nikhilsk98"
}

variable "environment" {
  description = "Deployment environment, used in the Environment tag."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "allowed_ssh_cidrs" {
  description = "CIDR blocks allowed to SSH (port 22) into the instance. Empty list = no inbound SSH at all."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.allowed_ssh_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"])
    error_message = "Each entry must be a valid CIDR, and 0.0.0.0/0 is not allowed. Use your own IP, e.g. 203.0.113.10/32."
  }
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB (free tier covers up to 30 GiB total)."
  type        = number
  default     = 8

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 30
    error_message = "root_volume_size must be between 8 and 30 GiB to stay inside the free tier."
  }
}

variable "create_artifact_bucket" {
  description = "Whether to create the versioned, encrypted S3 bucket for ML artifacts."
  type        = bool
  default     = true
}
