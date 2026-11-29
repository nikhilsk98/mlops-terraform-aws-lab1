# Remote state backend (disabled by default).
#
# By default this lab keeps state in a local terraform.tfstate file, which is
# fine for one person but breaks down for teams: state can't be shared, there
# is no locking, and the file (which can contain sensitive values) lives on a
# laptop. To switch to remote state:
#
#   1. Create an S3 bucket for state (separate from this config, with
#      versioning + encryption enabled).
#   2. Uncomment the block below and fill in the bucket name/region.
#   3. Run `terraform init -migrate-state` to move existing local state.
#
# `use_lockfile = true` enables native S3 state locking (Terraform >= 1.10),
# so a separate DynamoDB lock table is no longer required.
#
# Backend blocks cannot reference variables, so values must be literals or
# passed with `terraform init -backend-config=...`.

# terraform {
#   backend "s3" {
#     bucket       = "REPLACE-ME-terraform-state-bucket"
#     key          = "mlops-terraform-aws-lab1/terraform.tfstate"
#     region       = "us-east-1"
#     encrypt      = true
#     use_lockfile = true
#   }
# }
