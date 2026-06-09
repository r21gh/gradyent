# Module: eks (SKELETON)

> **Status: intentional skeleton.** The brief scopes deep implementation to networking/VPN and
> allows placeholders elsewhere. This module captures only the **network-relevant** EKS
> configuration - the segmentation story from `docs/diagrams/03-network-segmentation.md` - and
> leaves cluster/node/addon detail as clearly marked TODOs.

## What is modelled (network-relevant)

- **Private-only cluster endpoint** (`endpoint_public_access = false`) - the control plane is
  reachable only from inside the VPC / over the hybrid link.
- **Cluster in private subnets** of the workload VPC (no public subnets).
- **Secrets envelope encryption** with a KMS CMK (`eks-secrets` key from `modules/kms`).
- **Security Groups for Pods** (VPC CNI `ENABLE_POD_ENI`) - the per-pod L4 segmentation layer.
- **Default-deny Kubernetes NetworkPolicies** per namespace - see `network-policies/`.

## What is left as TODO (out of network scope)

- Node groups / Fargate profiles, autoscaling, AMI/runtime choices.
- IRSA roles for the ML pipeline, addons (CoreDNS, kube-proxy versions), GPU device plugins.
- Workload manifests (ingestion / training / inference / data-access deployments).

## How segmentation is enforced (the point of this skeleton)

| Layer | Where |
|-------|-------|
| Cluster reachable only privately | `endpoint_public_access = false` (this module) |
| Pod-to-pod default deny | `network-policies/00-default-deny.yaml` |
| Explicit allowed flows | `network-policies/10-allow-*.yaml` |
| Pod-level security groups | `SecurityGroupPolicy` CRD (`network-policies/20-sgp-*.yaml`) |

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.40 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_eks_cluster.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eks_cluster) | resource |
| [aws_iam_role.cluster](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.cluster](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_policy_document.cluster_assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix for resource names. | `string` | n/a | yes |
| <a name="input_private_subnet_ids"></a> [private\_subnet\_ids](#input\_private\_subnet\_ids) | Private subnets (workload tier) for the cluster ENIs and nodes. | `list(string)` | n/a | yes |
| <a name="input_secrets_kms_key_arn"></a> [secrets\_kms\_key\_arn](#input\_secrets\_kms\_key\_arn) | KMS CMK ARN for EKS secrets envelope encryption. | `string` | n/a | yes |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | EKS control-plane version. Track the latest version EKS supports; confirm it is GA before applying. | `string` | `"1.35"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_cluster_endpoint"></a> [cluster\_endpoint](#output\_cluster\_endpoint) | Private API server endpoint of the EKS cluster. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | Name of the EKS cluster. |
<!-- END_TF_DOCS -->
