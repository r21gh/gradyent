################################################################################
# EKS - SKELETON. Only network-relevant configuration is implemented; cluster/node
# detail is left as TODO (see README.md). The purpose here is to anchor the k8s
# segmentation design, not to ship a complete platform.
################################################################################

terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }
}

variable "name_prefix" {
  type        = string
  description = "Org/env/region prefix."
}
variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnets (workload tier) for the cluster ENIs and nodes."
}
variable "secrets_kms_key_arn" {
  type        = string
  description = "KMS CMK ARN for EKS secrets envelope encryption."
}
variable "kubernetes_version" {
  description = "EKS control-plane version. Track the latest version EKS supports; confirm it is GA before applying."
  type        = string
  default     = "1.35"
}
variable "tags" {
  type    = map(string)
  default = {}
}

# Cluster IAM role (minimal; addon/IRSA roles are TODO).
data "aws_iam_policy_document" "cluster_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cluster" {
  name               = "${var.name_prefix}-eks-cluster"
  assume_role_policy = data.aws_iam_policy_document.cluster_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_eks_cluster" "this" {
  name     = "${var.name_prefix}-eks"
  version  = var.kubernetes_version
  role_arn = aws_iam_role.cluster.arn

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = false # control plane reachable only privately / over hybrid link
  }

  # Envelope-encrypt Kubernetes secrets with a customer-managed CMK.
  encryption_config {
    provider {
      key_arn = var.secrets_kms_key_arn
    }
    resources = ["secrets"]
  }

  tags = var.tags

  # TODO: enable control-plane logging, configure access entries, addons, node groups.
}

output "cluster_name" {
  value = aws_eks_cluster.this.name
}
output "cluster_endpoint" {
  value = aws_eks_cluster.this.endpoint
}
