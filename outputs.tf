output "vpc_id" {
  description = "ID of the lab VPC."
  value       = aws_vpc.myvpc.id
}

output "subnet_id" {
  description = "ID of the lab subnet."
  value       = aws_subnet.mysubnet1.id
}

output "instance_id" {
  description = "ID of the EC2 instance."
  value       = aws_instance.myec2.id
}

output "instance_arn" {
  description = "ARN of the EC2 instance."
  value       = aws_instance.myec2.arn
}

output "ami_id" {
  description = "AMI chosen by the data source lookup."
  value       = data.aws_ami.amazon_linux.id
}

output "ami_name" {
  description = "Name of the AMI chosen by the data source lookup."
  value       = data.aws_ami.amazon_linux.name
}

output "common_tags" {
  description = "Tags applied to every resource via default_tags."
  value       = local.common_tags
}

output "instance_public_ip" {
  description = "Public IPv4 address of the EC2 instance."
  value       = aws_instance.myec2.public_ip
}

output "instance_public_dns" {
  description = "Public DNS name of the EC2 instance."
  value       = aws_instance.myec2.public_dns
}

output "security_group_id" {
  description = "ID of the EC2 security group."
  value       = aws_security_group.ec2.id
}

output "artifact_bucket_name" {
  description = "Name of the S3 artifact bucket (null if disabled)."
  value       = one(aws_s3_bucket.artifacts[*].bucket)
}

output "artifact_bucket_arn" {
  description = "ARN of the S3 artifact bucket (null if disabled)."
  value       = one(aws_s3_bucket.artifacts[*].arn)
}
