# Outputs for Redis on AWS EKS

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.redis_cluster.name
}

output "cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.redis_cluster.arn
}

output "cluster_endpoint" {
  description = "Endpoint for EKS cluster"
  value       = aws_eks_cluster.redis_cluster.endpoint
}

output "cluster_security_group_id" {
  description = "Security group ID for EKS cluster"
  value       = aws_eks_cluster.redis_cluster.vpc_config[0].cluster_security_group_id
}

output "cluster_certificate_authority_data" {
  description = "Certificate authority data for EKS cluster"
  value       = aws_eks_cluster.redis_cluster.certificate_authority[0].data
  sensitive   = true
}

output "cluster_oidc_issuer_url" {
  description = "OIDC issuer URL for EKS cluster"
  value       = aws_eks_cluster.redis_cluster.identity[0].oidc[0].issuer
}

output "node_group_arn" {
  description = "ARN of the EKS node group"
  value       = aws_eks_node_group.redis_nodes.arn
}

output "node_group_status" {
  description = "Status of the EKS node group"
  value       = aws_eks_node_group.redis_nodes.status
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.redis_vpc.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.redis_vpc.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.redis_public_subnets[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.redis_private_subnets[*].id
}

output "internet_gateway_id" {
  description = "ID of the internet gateway"
  value       = aws_internet_gateway.redis_igw.id
}

output "nat_gateway_ids" {
  description = "IDs of the NAT gateways"
  value       = aws_nat_gateway.redis_nat_gw[*].id
}

output "ecr_repository_url" {
  description = "URL of the ECR repository for Redis"
  value       = aws_ecr_repository.redis_repo.repository_url
}

output "ecr_sentinel_repository_url" {
  description = "URL of the ECR repository for Redis Sentinel"
  value       = aws_ecr_repository.redis_sentinel_repo.repository_url
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for Redis backups"
  value       = aws_s3_bucket.redis_backups.bucket
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket for Redis backups"
  value       = aws_s3_bucket.redis_backups.arn
}

output "rds_endpoint" {
  description = "Endpoint of the RDS Redis instance"
  value       = var.create_rds ? aws_db_instance.redis_rds[0].endpoint : null
}

output "rds_port" {
  description = "Port of the RDS Redis instance"
  value       = var.create_rds ? aws_db_instance.redis_rds[0].port : null
}

output "rds_arn" {
  description = "ARN of the RDS Redis instance"
  value       = var.create_rds ? aws_db_instance.redis_rds[0].arn : null
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.redis_cluster_logs.name
}

output "cloudwatch_log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.redis_cluster_logs.arn
}

# Connection information
output "kubectl_config" {
  description = "kubectl config command"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.redis_cluster.name}"
}

output "helm_repository_add" {
  description = "Helm repository add command"
  value       = "helm repo add bitnami https://charts.bitnami.com/bitnami"
}

output "helm_install_redis" {
  description = "Helm install Redis command"
  value       = "helm install redis bitnami/redis --namespace redis --create-namespace"
}

# Monitoring information
output "cloudwatch_dashboard_url" {
  description = "URL for CloudWatch dashboard"
  value       = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:"
}

output "eks_console_url" {
  description = "URL for EKS console"
  value       = "https://${var.aws_region}.console.aws.amazon.com/eks/home?region=${var.aws_region}#/clusters/${aws_eks_cluster.redis_cluster.name}"
}

# Security information
output "cluster_role_arn" {
  description = "ARN of the EKS cluster role"
  value       = aws_iam_role.redis_cluster_role.arn
}

output "node_role_arn" {
  description = "ARN of the EKS node role"
  value       = aws_iam_role.redis_node_role.arn
}

# Network information
output "public_subnet_cidrs" {
  description = "CIDR blocks of the public subnets"
  value       = aws_subnet.redis_public_subnets[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "CIDR blocks of the private subnets"
  value       = aws_subnet.redis_private_subnets[*].cidr_block
}

output "availability_zones" {
  description = "Availability zones used"
  value       = aws_subnet.redis_private_subnets[*].availability_zone
}

# Cost optimization
output "estimated_monthly_cost" {
  description = "Estimated monthly cost (USD)"
  value       = "~$50-200 (depending on usage and instance types)"
}

# Backup information
output "backup_s3_bucket" {
  description = "S3 bucket for backups"
  value       = aws_s3_bucket.redis_backups.bucket
}

output "backup_schedule" {
  description = "Backup schedule"
  value       = var.backup_schedule
}

# Auto scaling information
output "autoscaling_enabled" {
  description = "Whether auto scaling is enabled"
  value       = var.enable_autoscaling
}

output "min_replicas" {
  description = "Minimum number of replicas"
  value       = var.min_replicas
}

output "max_replicas" {
  description = "Maximum number of replicas"
  value       = var.max_replicas
}
