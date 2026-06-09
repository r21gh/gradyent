# Cost Estimate & Optimization

Order-of-magnitude **monthly** estimate for the **networking plane** (compute/storage/ML
excluded — those scale with workload, not this design). Figures use public eu-west-1 on-demand
pricing as of design time and are **planning estimates, not a quote** — validate with the AWS
Pricing Calculator before commit. Currency: USD.

## Steady-state monthly cost (networking only)

| Component | Qty / assumption | Est. $/mo | Notes |
|-----------|------------------|-----------|-------|
| Direct Connect port (Dedicated 1 Gbps) | 1 × ~$0.30/hr | **~220** | Port-hours only; data transfer below. |
| DX data transfer out (EU) | ~10 TB/mo × ~$0.02/GB | **~205** | Far cheaper than internet egress (~$0.09/GB). |
| Site-to-Site VPN connections | 2 × $0.05/hr | **~73** | Backup path; charged even when idle. |
| Transit Gateway attachments | ~8 × $0.05/hr | **~292** | VPCs + VPN + peering, per region pair. |
| TGW data processing | ~10 TB × $0.02/GB | **~205** | Per-GB through the hub. |
| Interface VPC endpoints | ~8 types × 3 AZ × 2 regions × $0.01/hr | **~350** | Consolidated in shared-svc VPC; gateway endpoints (S3/DDB) **free**. |
| AWS Network Firewall | 2 endpoints × ~$0.395/hr + data | **~600** | Largest single line; see optimization. |
| VPC Flow Logs (to CloudWatch+S3) | ingestion + storage | **~120** | Tunable via interval/sampling. |
| Route 53 health checks + zones | a handful | **~10** | |
| CloudWatch (metrics/alarms/dashboard) | custom metrics + alarms | **~40** | |
| KMS | ~10 CMKs × $1 + requests | **~30** | |
| **Approx. total (both regions)** | | **≈ $2,150 – $2,500/mo** | Networking plane only. |

> The DR region carries the same *network* plane (TGW, endpoints, NFW, VPN-capable) so it can
> fail over — that redundancy is most of the cost and is the deliberate price of 99.99% + DR.

## Optimization levers (and the trade-off each makes)

| Lever | Saving | Trade-off |
|-------|--------|-----------|
| **Gateway endpoints** for S3/DynamoDB | $0 vs. interface endpoint hours | None — always do this. |
| **Consolidate interface endpoints** in shared-svc VPC, share via TGW | ~½ the endpoint count | Slight extra TGW data-processing. |
| **Network Firewall: single endpoint / centralized** vs. per-AZ | up to ~⅔ of NFW cost | Reduced AZ-local resilience for inspection; acceptable if AZ-failure reroutes. |
| **Flow-log aggregation interval** 10-min + S3-only (drop CloudWatch ingest) | large on log spend | Less real-time query; keep CloudWatch only for security-relevant subnets. |
| **DR network footprint**: thin the DR endpoint set to essentials | endpoint hours | Slightly longer DR warm-up. |
| **DX commitment / right-sizing** | port + per-GB discounts | Commitment risk; revisit at steady volume. |
| **Single DX** (as designed) vs. dual DX | ~$425/mo + cross-connect | Loses the last 9 during DX maintenance — falls back to VPN bandwidth. |
| **S3 lifecycle** flow-log archive → Glacier/Deep Archive | ~80% of archive storage | Slower retrieval for forensic lookups. |

## Cost vs. reliability summary

The design spends deliberately on **two things**: (1) the **second connectivity path** (VPN
backup + dual devices), and (2) a **standing DR network plane**. Both are non-negotiable for a
24/7 mission-critical, sensitive-data platform. Everything else (endpoints, NFW, flow logs) is
optimized toward least-cost-that-meets-the-control. The biggest discretionary line is
**Network Firewall** — if centralized egress inspection requirements relax, that is where the
largest saving lives.
