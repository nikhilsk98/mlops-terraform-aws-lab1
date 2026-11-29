locals {
  name_prefix = "${var.project_name}-${var.environment}"

  # Applied to every resource through the provider's default_tags block,
  # so individual resources only need to add their own Name tag.
  common_tags = {
    Project     = var.project_name
    Owner       = var.owner
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
