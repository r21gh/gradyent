# EKS skeleton. Only the network-relevant settings are implemented; the cluster, nodes,
# and add-ons are left as TODOs (see README.md). The point of this module is to anchor the
# Kubernetes segmentation design, not to ship a complete platform.

# Cluster IAM role (minimal; add-on and IRSA roles are TODO).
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

  # Ship all control-plane logs to CloudWatch (audit and authenticator especially).
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = false # control plane reachable only privately / over the hybrid link
  }

  # Envelope-encrypt Kubernetes secrets with a customer-managed CMK.
  encryption_config {
    provider {
      key_arn = var.secrets_kms_key_arn
    }
    resources = ["secrets"]
  }

  tags = var.tags

  # TODO: configure access entries, add-ons, node groups.
}
