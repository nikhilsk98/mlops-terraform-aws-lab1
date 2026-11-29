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
