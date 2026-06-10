# Terraform - layout & apply order

```
modules/
  networking/       VPC + tiered private subnets + route tables + NACLs
  transit-gateway/  TGW hub + segmentation route tables + attachments
  vpn/              dual customer GW + dual BGP VPN connections (4 tunnels) + ECMP
  dx/               DX Gateway + transit VIF + per-region associations
  endpoints/        PrivateLink interface + gateway endpoints
  firewall/         AWS Network Firewall (egress allow-list) + logging
  kms/              customer-managed CMKs (admin/user separation, rotation)
  observability/    flow logs + VPN/DX/TGW alarms + composite + dashboard + SNS
  security/         GuardDuty + Security Hub + Config + CloudTrail + account baseline
  eks/              SKELETON - network-relevant config + NetworkPolicy/SGP manifests
  region/           composition: assembles the full per-region fabric
envs/
  prod-primary/     eu-west-1  (active)  -> module.region + EKS + VPN
  prod-dr/          eu-central-1 (warm standby) -> module.region + EKS [+ optional VPN]
global/
  dx-gateway/       DX Gateway associated to BOTH regional TGWs (reads env remote state)
  tgw-peering/      cross-region TGW peering (requester primary / accepter DR)
  route53/          health-checked DNS failover (primary -> DR)
```

## Dependency / apply order

```
1. (bootstrap, out-of-band)  state bucket + KMS + Secrets Manager PSKs + DX order
2. envs/prod-primary         creates primary TGW (others read its remote state)
3. envs/prod-dr              creates DR TGW
4. global/dx-gateway         associates DX Gateway to both TGWs
5. global/tgw-peering        peers the two TGWs + cross-region routes
6. global/route53            app-level failover records
```

```mermaid
flowchart LR
    BOOT[bootstrap state/KMS/secrets] --> PRIM[prod-primary]
    BOOT --> DR[prod-dr]
    PRIM --> DXGW[global/dx-gateway]
    DR --> DXGW
    PRIM --> PEER[global/tgw-peering]
    DR --> PEER
    PRIM --> R53[global/route53]
    DR --> R53
```

## Per-stack workflow

```bash
cd envs/prod-primary
terraform init
terraform fmt -recursive ../../
terraform validate
terraform plan  -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

## Conventions

- Provider `~> 6.0`, Terraform `>= 1.10`. Backends use S3 + native lockfile + SSE-KMS.
- Naming: `{org}-{env}-{region-short}-{component}` via each stack's `name_prefix` local.
- No secrets in code: IPsec PSKs and BGP auth keys come from Secrets Manager by ARN.
- Cross-stack wiring uses `terraform_remote_state`, not copy/pasted IDs.
- Modules ship native tests (`<module>/tests/*.tftest.hcl`) that run offline with mock
  providers - `make test`, or `terraform -chdir=modules/<m> test`. They cover CIDR math, input
  validation, crypto defaults, and conditional resource creation.
