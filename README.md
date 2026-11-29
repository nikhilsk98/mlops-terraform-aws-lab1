# MLOps Terraform AWS Lab 1 (Beginner), My Version

This is my take on the **Terraform AWS Lab 1 (Beginner)** from the Northeastern MLOps course. The original lab teaches the basic Terraform workflow (`init`, `plan`, `apply`, change a resource, add more resources, `destroy`) by provisioning an EC2 instance, a VPC, and a subnet on AWS.

I worked through the lab's parts. Then I reworked the configuration so it's parameterized, tagged, safer by default, and closer to what I'd actually use for an ML project, while keeping everything inside the AWS free tier.

## What this provisions

| Resource | Purpose |
|---|---|
| `aws_vpc` | Dedicated lab VPC (`10.0.0.0/16` by default) with DNS hostnames on |
| `aws_subnet` | Public subnet in the first available AZ |
| `aws_internet_gateway` + `aws_route_table` (+ association) | Makes the subnet actually public |
| `aws_security_group` + ingress/egress rules | SSH only from CIDRs I explicitly allow, with all outbound traffic allowed |
| `aws_instance` | `t2.micro` Amazon Linux 2023 instance inside the lab subnet, with IMDSv2 required and an encrypted gp3 root volume |
| `aws_s3_bucket` (+ versioning, encryption, public access block) | Private bucket for ML artifacts, such as models and datasets |

Every resource gets `Project`, `Owner`, `Environment`, and `ManagedBy` tags.

## How the lab's parts map to this repo

1. **Part 1, Setup:** Terraform is installed, the config is in this repo, and `terraform init` downloads the pinned AWS provider.
2. **Part 2, Plan and apply:** `terraform plan` / `terraform apply` (see "How to run it").
3. **Part 3, Modify resources:** the lab adds a `Name` tag to the instance. Here every resource has a `Name` built from `local.name_prefix`, plus shared tags.
4. **Part 4, Add more resources:** the lab adds a VPC and a subnet. Here they're included, and the instance actually runs inside them (see below).
5. **Part 5, Destroy:** `terraform destroy`. You can also delete a single resource by removing it from the config and running `terraform apply`. For example, `create_artifact_bucket = false` removes the S3 bucket.
6. **Part 6, State and `.terraform/`:** covered in the "Terraform files" section below. Both are git-ignored here.

## Modifications from the original lab

1. **Moved hardcoded values into variables** (`variables.tf`, `terraform.tfvars.example`)
   The original hardcoded the region, AMI, instance type, and CIDRs. Every variable now has a type, a description, and a default. Several also have `validation` blocks. For example, `instance_type` only accepts free-tier types, and `allowed_ssh_cidrs` rejects `0.0.0.0/0`. I can retarget the lab without editing the resource code.

2. **Look up the AMI with a data source instead of a hardcoded ID** (`data "aws_ami"`)
   AMI IDs are region-specific and go stale. The original ID only works in `us-east-1`. A filtered `aws_ami` lookup always returns the latest Amazon Linux 2023 image for whatever region I pick.

3. **Pinned versions** (`versions.tf`, `.terraform.lock.hcl`)
   I added a `required_version` and pinned the AWS provider to `~> 5.0`, then committed the lock file. Everyone who runs this gets the same provider build.

4. **Consistent tagging through `locals`** (`locals.tf`)
   `common_tags` (Project, Owner, Environment, ManagedBy) is applied to everything through the provider's `default_tags`. Resources only set their own `Name`. This helps with cost tracking and with finding lab resources in the console.

5. **Fixed the networking so the VPC is actually used**
   In the original lab, the EC2 instance launched into the account's *default* VPC, and the lab VPC and subnet sat unused next to it. I added an internet gateway, a route table, and an association, then put the instance into the lab subnet with a security group attached.

6. **Security group with restricted ingress**
   No inbound traffic is allowed by default. SSH opens only for the CIDRs listed in `allowed_ssh_cidrs`, for example my own `/32`. I also required IMDSv2 and encrypted the root volume. Both cost nothing and are good defaults.

7. **Added an S3 artifact bucket**
   This is a private bucket with versioning, SSE-S3 encryption, and all public access blocked. It's the kind of bucket an MLOps pipeline uses to store model artifacts. Its name includes the account ID and region so it's globally unique, and `create_artifact_bucket = false` turns it off.

8. **Outputs** (`outputs.tf`)
   The config exposes the VPC, subnet, instance, and security group IDs, the instance ARN, the public IP and DNS, the resolved AMI ID and name, the S3 bucket name and ARN, and the tag map.

9. **Remote-state-ready backend** (`backend.tf`)
   This is a commented-out S3 backend with native lockfile locking. The comments explain why remote state matters and how to migrate with `terraform init -migrate-state`.

10. **A `.gitignore` for Terraform**
    It keeps `.terraform/`, `*.tfstate*`, real `*.tfvars`, saved plans, and crash logs out of git.

## Validation status

- `terraform fmt -recursive`: clean
- `terraform init`: succeeds (hashicorp/aws provider, pinned to `~> 5.0`)
- `terraform validate`: `Success! The configuration is valid.`
- `terraform plan` / `apply` / `destroy`: run end to end on an AWS Academy Learner Lab account (`us-east-1`). See "Execution Evidence" below.

## Execution Evidence

Run on an AWS Academy Learner Lab account in `us-east-1`. Output is trimmed, and the AWS account ID is redacted as `<ACCOUNT_ID>`.

### Part 2: Plan and apply

`terraform plan` with the default variables:

```
  # aws_instance.myec2 will be created
  # aws_internet_gateway.igw will be created
  # aws_route_table.public will be created
  # aws_route_table_association.public will be created
  # aws_s3_bucket.artifacts[0] will be created
  # aws_s3_bucket_public_access_block.artifacts[0] will be created
  # aws_s3_bucket_server_side_encryption_configuration.artifacts[0] will be created
  # aws_s3_bucket_versioning.artifacts[0] will be created
  # aws_security_group.ec2 will be created
  # aws_subnet.mysubnet1 will be created
  # aws_vpc.myvpc will be created
  # aws_vpc_security_group_egress_rule.all will be created
Plan: 12 to add, 0 to change, 0 to destroy.
```

Free-tier check: one `t2.micro` with an 8 GiB encrypted gp3 volume. There's no NAT gateway and no Elastic IP.

`terraform apply -auto-approve` created the VPC, subnet, internet gateway, route table, association, security group, egress rule and EC2 instance. The S3 bucket was created but then failed with:

```
Error: reading S3 Bucket (mlops-tf-lab1-dev-artifacts-<ACCOUNT_ID>-us-east-1) object lock configuration:
... AccessDenied: ... not authorized to perform: s3:GetBucketObjectLockConfiguration ...
with an explicit deny in a service control policy
```

The Terraform AWS provider reads a bucket's object-lock configuration after creating it, and the Learner Lab account's service control policy denies that call. It's an account restriction, not a configuration error, and it would fail the same way on every refresh. So I removed the bucket with the configuration's own toggle, which also covers the lab's "remove a single resource" step (Part 5). I passed it on the command line, so the committed default is unchanged:

```
$ terraform apply -auto-approve -refresh=false -var create_artifact_bucket=false
  # aws_s3_bucket.artifacts[0] will be destroyed
  # (because index [0] is out of range for count)
Plan: 0 to add, 0 to change, 1 to destroy.
aws_s3_bucket.artifacts[0]: Destruction complete after 0s
Apply complete! Resources: 0 added, 0 changed, 1 destroyed.
```

On a regular AWS account, the bucket and its three settings are created normally (12 resources).

`terraform output` after apply:

```
ami_id               = "ami-000d209a4fc9822c4"
ami_name             = "al2023-ami-2023.12.20261127.0-kernel-6.18-x86_64"
common_tags          = { Environment = "dev", ManagedBy = "Terraform", Owner = "nikhilsk98", Project = "mlops-tf-lab1" }
instance_arn         = "arn:aws:ec2:us-east-1:<ACCOUNT_ID>:instance/i-05fdbe143d347a5f9"
instance_id          = "i-05fdbe143d347a5f9"
instance_public_dns  = "ec2-184-198-219-151.compute-1.amazonaws.com"
instance_public_ip   = "184.198.219.151"
security_group_id    = "sg-03b6998930138f1e3"
subnet_id            = "subnet-015b4ac99103ea9a9"
vpc_id               = "vpc-05f87e3d368b71898"
```

### Part 3: Modify a resource (in-place update)

I changed the `Owner` tag, which reaches every resource through `default_tags`, and re-applied:

```
$ terraform plan -var create_artifact_bucket=false -var owner=nikhilsk98-modified
  # aws_instance.myec2 will be updated in-place
  # aws_internet_gateway.igw will be updated in-place
  # aws_route_table.public will be updated in-place
  # aws_security_group.ec2 will be updated in-place
  # aws_subnet.mysubnet1 will be updated in-place
  # aws_vpc.myvpc will be updated in-place
  # aws_vpc_security_group_egress_rule.all will be updated in-place
          ~ "Owner"       = "nikhilsk98" -> "nikhilsk98-modified"
Plan: 0 to add, 7 to change, 0 to destroy.

$ terraform apply -auto-approve -var create_artifact_bucket=false -var owner=nikhilsk98-modified
aws_instance.myec2: Modifications complete after 2s [id=i-05fdbe143d347a5f9]
Apply complete! Resources: 0 added, 7 changed, 0 destroyed.
```

The instance kept its ID (`i-05fdbe143d347a5f9`) and stayed `running`, and AWS showed the new tag (`Owner = nikhilsk98-modified`). Nothing was replaced.

### Part 4: Inspect state

```
$ terraform state list
data.aws_ami.amazon_linux
data.aws_availability_zones.available
data.aws_caller_identity.current
aws_instance.myec2
aws_internet_gateway.igw
aws_route_table.public
aws_route_table_association.public
aws_security_group.ec2
aws_subnet.mysubnet1
aws_vpc.myvpc
aws_vpc_security_group_egress_rule.all

$ terraform show   (excerpt)
# aws_instance.myec2:
    id             = "i-05fdbe143d347a5f9"
    instance_state = "running"
    instance_type  = "t2.micro"
# aws_subnet.mysubnet1:
    cidr_block     = "10.0.1.0/24"
# aws_vpc.myvpc:
    cidr_block     = "10.0.0.0/16"
```

### Part 5: Destroy

```
$ terraform destroy -auto-approve -var create_artifact_bucket=false -var owner=nikhilsk98-modified
Plan: 0 to add, 0 to change, 8 to destroy.
Destroy complete! Resources: 8 destroyed.
```

Checked afterwards with the AWS CLI:
- the instance is `terminated`
- no lab VPCs, security groups or internet gateways remain
- no lab S3 buckets, EBS volumes or Elastic IPs remain
- `terraform state list` shows no managed resources

## Free-tier notes

- `t2.micro` / `t3.micro` with an 8 GiB gp3 root volume. Validation caps the volume at 30 GiB.
- There's no NAT gateway and no Elastic IP, which are the usual surprise charges.
- S3 storage is tiny unless you upload to the bucket.
- Since February 2024, AWS charges for public IPv4 addresses (about $0.005/hr). The free tier covers 750 hrs/month for the first year. Run `terraform destroy` when you're done.

## Prerequisites

- An AWS account with credentials configured: an AWS CLI profile (`aws configure`) or the `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` env vars. Don't put keys in `.tf` or `.tfvars` files.
- Terraform >= 1.5 ([install guide](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli)).
- IAM permissions for EC2, VPC, and S3.

## How to run it

```bash
# 1. Optional: customize variables
cp terraform.tfvars.example terraform.tfvars
#    e.g. set allowed_ssh_cidrs = ["<your-ip>/32"], owner, aws_profile

# 2. Download the provider and set up the working dir
terraform init

# 3. Format and sanity-check
terraform fmt -recursive
terraform validate

# 4. Preview the changes
terraform plan

# 5. Create the resources (type "yes" to confirm)
terraform apply

# 6. Read the outputs again at any time
terraform output

# 7. Tear everything down so nothing keeps billing
terraform destroy
```

## Outputs

| Output | Description |
|---|---|
| `vpc_id` | ID of the lab VPC |
| `subnet_id` | ID of the public subnet |
| `security_group_id` | ID of the EC2 security group |
| `instance_id` | EC2 instance ID |
| `instance_arn` | EC2 instance ARN |
| `instance_public_ip` | Public IPv4 of the instance |
| `instance_public_dns` | Public DNS name of the instance |
| `ami_id` / `ami_name` | AMI chosen by the data source |
| `artifact_bucket_name` / `artifact_bucket_arn` | S3 artifact bucket (null if disabled) |
| `common_tags` | Tags applied to all resources |

## Terraform files

- **`terraform.tfstate`** is Terraform's record of what it manages. It's JSON and can contain sensitive values. Never edit it by hand or commit it; use a remote backend (see `backend.tf`) for anything shared.
- **`.terraform/`** is created by `terraform init` and holds the downloaded providers and modules. It's local only and git-ignored.
- **`.terraform.lock.hcl`** records the exact provider versions and hashes. It *should* be committed.

## Repo layout

```
.
├── backend.tf                 # commented-out S3 remote state backend
├── locals.tf                  # name prefix + common tags
├── main.tf                    # data sources, networking, SG, EC2, S3
├── outputs.tf                 # useful IDs, ARNs, IP/DNS, bucket name
├── variables.tf               # all inputs with types, defaults, validation
├── versions.tf                # Terraform/provider pins + provider config
├── terraform.tfvars.example   # template, copy to terraform.tfvars
└── .gitignore
```

## Credit

This builds on the original lab from Ramin Mohammadi's MLOps course repo: [raminmohammadi/MLOps, Labs/Terraform_Labs/AWS/Lab1_Beginner](https://github.com/raminmohammadi/MLOps/tree/main/Labs/Terraform_Labs/AWS/Lab1_Beginner).
