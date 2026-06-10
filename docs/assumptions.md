# Assumptions Log

No guidance was provided on IP ranges, regions, naming, or RPO/RTO. These are the
decisions I made and would confirm with stakeholders on day one. Each is reversible - they
are surfaced as Terraform variables, not hard-coded.

## Regions & data residency

| Decision | Value | Rationale |
|----------|-------|-----------|
| Primary region | `eu-west-1` (Ireland) | EU data residency (GDPR); mature region, full service coverage. |
| DR region | `eu-central-1` (Frankfurt) | Second EU region for data residency; geographically/failure-domain separate from Ireland. |
| Data residency boundary | EU only | Sensitive data assumed in-scope for GDPR; no data leaves the EU. KMS keys are regional. |

## IP address plan

Single RFC1918 supernet `10.0.0.0/8`, carved so on-prem and each region never overlap
(required for routed connectivity - overlapping CIDRs break BGP/route propagation).

| Network | CIDR | Notes |
|---------|------|-------|
| On-prem data center | `10.0.0.0/16` | Advertised into AWS via BGP over DX + VPN. |
| Reserved (future on-prem / branch) | `10.1.0.0/16` - `10.9.0.0/16` | Headroom. |
| **Primary region** (`eu-west-1`) | three `/16`s below | See note: no single aligned `/14` covers them. |
| - Workload VPC (EKS) | `10.10.0.0/16` | Private subnets only. |
| - Inspection VPC | `10.11.0.0/16` | AWS Network Firewall. |
| - Shared-services VPC | `10.12.0.0/16` | VPC endpoints, DNS, CI runners. |
| **DR region** (`eu-central-1`) | three `/16`s below | Mirrors primary, non-overlapping. |
| - Workload VPC (EKS) | `10.20.0.0/16` | |
| - Inspection VPC | `10.21.0.0/16` | |
| - Shared-services VPC | `10.22.0.0/16` | |

> **CIDR note.** `10.10.0.0/14` is *not* a valid network address (the aligned `/14` holding
> `10.10` is `10.8.0.0/14`, which also would not cover the `10.12` shared VPC). So the code does
> not use a single regional summary: security groups, the firewall HOME_NET, and the Direct
> Connect advertisement all use the explicit list of the three `/16` VPC CIDRs, which are all
> valid network addresses. A `terraform test` asserting the endpoint security group catches this
> class of mistake.

Per-VPC subnetting: 3 AZs × {private-workload, private-data, tgw-attachment, firewall}
`/20`-`/24` subnets. See `terraform/modules/networking`.

## BGP / ASN plan

| Entity | ASN | Notes |
|--------|-----|-------|
| On-prem (customer) | `65000` | Private ASN. |
| Direct Connect Gateway | `64512` | Amazon-side ASN for DXGW. |
| Transit Gateway - primary | `64513` | |
| Transit Gateway - DR | `64514` | Distinct ASN keeps cross-region peering routing unambiguous. |

**Route preference:** on-prem advertises the same prefixes over both DX and VPN. DX is made
primary by (a) AWS preferring DX over VPN for the same prefix by default on a TGW, and
(b) on-prem applying higher BGP `local-preference` to DX-learned routes and AS-path
prepending VPN advertisements. See `docs/design.md#routing`.

## Reliability targets (assumed)

| Metric | Target | Basis |
|--------|--------|-------|
| Connectivity availability | 99.99% | Dual-path (DX + VPN), each redundant. |
| **RPO** | ≤ 5 min | Async S3 CRR + DB replication; warm standby. |
| **RTO** | ≤ 30 min | Warm standby - capacity pre-provisioned at reduced scale, scaled on failover. |
| DR strategy | **Warm standby** | Cheaper than hot/active-active, far faster than pilot-light/backup-restore. |

## VPN posture

- **Active/active**, **2 VPN connections** to **2 independent on-prem CGW devices** = **4 IPsec tunnels**.
- ECMP enabled on the Transit Gateway so both connections carry traffic when DX is down.
- This protects against single-tunnel *and* single-on-prem-device failure, not just tunnel flaps.

## Placeholders that must be supplied for a real apply

| Placeholder | Where | Real source |
|-------------|-------|-------------|
| `dx_connection_id` | `terraform/global/dx-gateway` | AWS Direct Connect order / LOA-CFA from colo provider. |
| `customer_gateway_ip_*` | env tfvars | On-prem router public IPs. |
| Account ID / `assume_role` | provider blocks | Target AWS account. |
| Terraform state backend (S3+DynamoDB) | `backend.tf` | Bootstrapped separately. |
| Route 53 hosted zone | `terraform/global/route53` | Existing public/private zone. |

## Naming convention

`{org}-{env}-{region-short}-{component}` - e.g. `gradyent-prod-euw1-tgw`,
`gradyent-prod-euc1-vpn-a`. `region-short`: `euw1`, `euc1`. Driven by a `name_prefix` local.
