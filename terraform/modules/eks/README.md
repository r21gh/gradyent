# Module: eks (SKELETON)

> **Status: intentional skeleton.** The brief scopes deep implementation to networking/VPN and
> allows placeholders elsewhere. This module captures only the **network-relevant** EKS
> configuration — the segmentation story from `docs/diagrams/03-network-segmentation.md` — and
> leaves cluster/node/addon detail as clearly marked TODOs.

## What is modelled (network-relevant)

- **Private-only cluster endpoint** (`endpoint_public_access = false`) — the control plane is
  reachable only from inside the VPC / over the hybrid link.
- **Cluster in private subnets** of the workload VPC (no public subnets).
- **Secrets envelope encryption** with a KMS CMK (`eks-secrets` key from `modules/kms`).
- **Security Groups for Pods** (VPC CNI `ENABLE_POD_ENI`) — the per-pod L4 segmentation layer.
- **Default-deny Kubernetes NetworkPolicies** per namespace — see `network-policies/`.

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
