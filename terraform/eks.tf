# EKS Cluster Module
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = local.cluster_name
  cluster_version = var.eks_version

  # Networking
  vpc_id                   = var.vpc_id
  subnet_ids               = local.private_subnet_ids
  control_plane_subnet_ids = local.private_subnet_ids

  # Cluster endpoint configuration
  cluster_endpoint_private_access = var.enable_private_endpoint
  cluster_endpoint_public_access  = var.enable_public_endpoint
  cluster_endpoint_public_access_cidrs = var.public_access_cidrs

  # Cluster encryption
  cluster_encryption_config = {
    resources        = ["secrets"]
    provider_key_arn = aws_kms_key.eks.arn
  }

  # Cluster addons
  cluster_addons = {
    coredns = {
      most_recent = true
      configuration_values = jsonencode({
        computeType = "Fargate"
        resources = {
          limits = {
            cpu    = "100m"
            memory = "150Mi"
          }
          requests = {
            cpu    = "100m"
            memory = "150Mi"
          }
        }
      })
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      most_recent = true
      configuration_values = jsonencode({
        env = {
          ENABLE_PREFIX_DELEGATION = "true"
          WARM_PREFIX_TARGET       = "1"
        }
      })
    }
    aws-ebs-csi-driver = {
      most_recent = true
      service_account_role_arn = aws_iam_role.ebs_csi_driver.arn
    }
  }

  # EKS Managed Node Groups
  eks_managed_node_groups = {
    main = {
      name = "${local.cluster_name}-node-group"

      instance_types = var.node_instance_types
      capacity_type  = "ON_DEMAND"

      min_size     = var.node_min_size
      max_size     = var.node_max_size
      desired_size = var.node_desired_size

      disk_size = var.node_disk_size
      disk_type = "gp3"
      disk_encrypted = true
      disk_kms_key_id = aws_kms_key.eks.arn

      # Subnet configuration
      subnet_ids = local.private_subnet_ids

      # Launch template
      create_launch_template = true
      launch_template_name   = "${local.cluster_name}-node-template"

      # Security group rules
      vpc_security_group_ids = [aws_security_group.eks_nodes_additional.id]

      # IAM role
      iam_role_additional_policies = {
        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
        CloudWatchAgentServerPolicy  = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
      }

      # Labels
      labels = {
        Environment = var.environment
        NodeGroup   = "main"
      }

      # Taints (optional - uncomment if needed)
      # taints = [
      #   {
      #     key    = "dedicated"
      #     value  = "application"
      #     effect = "NoSchedule"
      #   }
      # ]

      # Tags
      tags = merge(
        local.common_tags,
        {
          Name = "${local.cluster_name}-node-group"
          "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
          "k8s.io/cluster-autoscaler/enabled" = "true"
        }
      )

      # User data
      enable_bootstrap_user_data = true
      pre_bootstrap_user_data = <<-EOT
        #!/bin/bash
        set -ex
        # Install CloudWatch agent
        wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
        rpm -U ./amazon-cloudwatch-agent.rpm
        
        # Configure kubelet
        echo "KUBELET_EXTRA_ARGS=--max-pods=110" >> /etc/sysconfig/kubelet
      EOT

      # Metadata options
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 2
        instance_metadata_tags      = "enabled"
      }

      # Update configuration
      update_config = {
        max_unavailable_percentage = 33
      }

      # Block device mappings
      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = var.node_disk_size
            volume_type           = "gp3"
            iops                  = 3000
            throughput            = 150
            encrypted             = true
            kms_key_id            = aws_kms_key.eks.arn
            delete_on_termination = true
          }
        }
      }
    }
  }

  # Cluster security group rules
  cluster_security_group_additional_rules = {
    ingress_jenkins = {
      description = "Jenkins server access to EKS API"
      protocol    = "tcp"
      from_port   = 443
      to_port     = 443
      type        = "ingress"
      cidr_blocks = ["${var.jenkins_server_ip}/32"]
    }
  }

  # Node security group rules
  node_security_group_additional_rules = {
    ingress_self_all = {
      description = "Node to node all traffic"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true
    }
    ingress_cluster_all = {
      description                   = "Cluster to node all traffic"
      protocol                      = "-1"
      from_port                     = 0
      to_port                       = 0
      type                          = "ingress"
      source_cluster_security_group = true
    }
    ingress_alb = {
      description              = "ALB to nodes"
      protocol                 = "tcp"
      from_port                = 30080
      to_port                  = 32767
      type                     = "ingress"
      source_security_group_id = aws_security_group.alb.id
    }
    egress_all = {
      description = "Node all egress"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "egress"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  # Manage aws-auth configmap
  manage_aws_auth_configmap = true
  
  aws_auth_roles = [
    {
      rolearn  = aws_iam_role.jenkins_eks_deploy.arn
      username = "jenkins"
      groups   = ["system:masters"]
    }
  ]

  # Enable IRSA (IAM Roles for Service Accounts)
  enable_irsa = true

  tags = merge(
    local.common_tags,
    {
      Name = local.cluster_name
    }
  )
}

# Additional security group for EKS nodes
resource "aws_security_group" "eks_nodes_additional" {
  name_prefix = "${local.cluster_name}-nodes-additional-"
  description = "Additional security group for EKS nodes"
  vpc_id      = var.vpc_id

  tags = merge(
    local.common_tags,
    {
      Name = "${local.cluster_name}-nodes-additional"
    }
  )
}

# KMS key for EKS cluster encryption
resource "aws_kms_key" "eks" {
  description             = "KMS key for ${local.cluster_name} encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name = "${local.cluster_name}-kms-key"
    }
  )
}

resource "aws_kms_alias" "eks" {
  name          = "alias/${local.cluster_name}"
  target_key_id = aws_kms_key.eks.key_id
}

# CloudWatch Log Group for EKS
resource "aws_cloudwatch_log_group" "eks" {
  name              = "/aws/eks/${local.cluster_name}/cluster"
  retention_in_days = 7

  tags = merge(
    local.common_tags,
    {
      Name = "${local.cluster_name}-logs"
    }
  )
}

# Enable EKS cluster logging
resource "aws_eks_cluster_logging" "cluster" {
  cluster_name = module.eks.cluster_name

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  depends_on = [
    aws_cloudwatch_log_group.eks
  ]
}
