output "eks_cluster_id" {
  description = "EKS cluster ID"
  value       = module.eks.cluster_id
}

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Endpoint for EKS cluster API server"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "eks_cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = module.eks.cluster_arn
}

output "eks_cluster_version" {
  description = "Kubernetes version of the EKS cluster"
  value       = module.eks.cluster_version
}

output "eks_node_group_id" {
  description = "EKS node group ID"
  value       = module.eks.eks_managed_node_groups["main"].node_group_id
}

output "eks_node_group_arn" {
  description = "ARN of the EKS node group"
  value       = module.eks.eks_managed_node_groups["main"].node_group_arn
}

output "eks_node_security_group_id" {
  description = "Security group ID for EKS nodes"
  value       = module.eks.node_security_group_id
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC provider for EKS"
  value       = module.eks.oidc_provider_arn
}

output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = aws_ecr_repository.app.repository_url
}

output "ecr_repository_arn" {
  description = "ARN of the ECR repository"
  value       = aws_ecr_repository.app.arn
}

output "alb_security_group_id" {
  description = "Security group ID for ALB"
  value       = aws_security_group.alb.id
}

output "route53_record_name" {
  description = "Route53 record name for the application"
  value       = aws_route53_record.app.name
}

output "route53_record_fqdn" {
  description = "Fully qualified domain name of the Route53 record"
  value       = aws_route53_record.app.fqdn
}

output "application_url" {
  description = "Full URL to access the application"
  value       = "https://${aws_route53_record.app.fqdn}"
}

output "acm_certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = var.acm_certificate_arn != "" ? var.acm_certificate_arn : aws_acm_certificate.app[0].arn
}

output "aws_load_balancer_controller_role_arn" {
  description = "ARN of IAM role for AWS Load Balancer Controller"
  value       = aws_iam_role.aws_load_balancer_controller.arn
}

output "external_dns_role_arn" {
  description = "ARN of IAM role for External DNS"
  value       = aws_iam_role.external_dns.arn
}

output "cluster_autoscaler_role_arn" {
  description = "ARN of IAM role for Cluster Autoscaler"
  value       = aws_iam_role.cluster_autoscaler.arn
}

output "jenkins_role_arn" {
  description = "ARN of IAM role for Jenkins to deploy to EKS"
  value       = aws_iam_role.jenkins_eks_deploy.arn
}

output "kubectl_config_command" {
  description = "Command to configure kubectl"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "deployment_instructions" {
  description = "Instructions for deploying the application"
  value = <<-EOT
    
    ========================================
    DEPLOYMENT INSTRUCTIONS
    ========================================
    
    1. Configure kubectl:
       ${local.kubectl_config_command}
    
    2. Verify cluster access:
       kubectl get nodes
    
    3. Deploy the application:
       kubectl apply -f kubernetes/deployment.yaml
       kubectl apply -f kubernetes/service.yaml
       kubectl apply -f kubernetes/ingress.yaml
    
    4. Access your application:
       URL: https://${aws_route53_record.app.fqdn}
    
    5. Update Jenkinsfile with:
       - DOCKER_REGISTRY: ${aws_ecr_repository.app.repository_url}
       - EKS_CLUSTER_NAME: ${module.eks.cluster_name}
    
    6. Update kubernetes/ingress.yaml with:
       - ALB Certificate ARN: ${var.acm_certificate_arn != "" ? var.acm_certificate_arn : aws_acm_certificate.app[0].arn}
       - Security Group: ${aws_security_group.alb.id}
       - Subnets: ${join(",", local.public_subnet_ids)}
       - Host: ${aws_route53_record.app.fqdn}
    
    ========================================
  EOT
}

locals {
  kubectl_config_command = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}
