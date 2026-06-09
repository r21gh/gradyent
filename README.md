# Mission-Critical Hybrid Cloud Network Architecture

Reference implementation of a **hybrid, dual-region, BGP-routed network** connecting an
on-premises data center to AWS for a data-intensive organization running ML pipelines on
sensitive data.

> **Scope of this repository.** Networking and VPN components are implemented to
> production quality. Compute / ML / data components are intentionally left as documented
> skeletons. The repo is designed to be *read and reasoned about*, not necessarily applied
> end-to-end (it references a real Direct Connect cross-connect and on-prem BGP peer that
> only exist in a live environment).

---

## TL;DR architecture

```
On-prem DC ──┬── AWS Direct Connect (PRIMARY, BGP)  ─────────────┐
             │                                                    ▼
             └── 2× Site-to-Site VPN (FAILOVER, 4 tunnels, ECMP) ─┤
                                                                   │
                                              Direct Connect Gateway (global)
                                                       │
                          ┌────────────────────────────┴───────────────────────────┐
                          ▼                                                          ▼
                Transit Gateway (eu-west-1, PRIMARY)              Transit Gateway (eu-central-1, DR)
                  │      │        │                                  │       │        │
            inspection workload shared-svc                    inspection workload shared-svc
              (NFW)    (EKS)    (endpoints)                     (NFW)    (EKS)    (endpoints)
```

- **Primary path:** Direct Connect. **Failover:** dual Site-to-Site VPN (active/active, 4 tunnels, ECMP).
- **Routing:** dynamic **BGP** end to end - DX preferred via `local-pref`, VPN withdraws/advertises automatically on failure.
- **Two EU regions:** `eu-west-1` (primary) ↔ `eu-central-1` (DR), TGW-peered, **warm-standby DR**.
- **Security first:** PrivateLink-only access to AWS services, KMS-everywhere, centralized egress inspection (AWS Network Firewall), default-deny k8s NetworkPolicies, GuardDuty/Security Hub/Config.
- **Observability:** CloudWatch metrics/alarms/dashboards + VPC Flow Logs today; **LGTM (Loki/Grafana/Tempo/Mimir)** documented as the next-step evolution.

## Repository layout

| Path | Purpose |
|------|---------|
| `docs/design.md` | Full design: decisions, trade-offs, routing & failover behaviour |
| `docs/threat-model.md` | STRIDE-style threat model and mitigations |
| `docs/cost-estimate.md` | Monthly cost estimate + optimization levers |
| `docs/assumptions.md` | Assumptions log (IP plan, ASNs, regions, RPO/RTO) |
| `docs/observability-roadmap.md` | CloudWatch baseline → LGTM migration plan |
| `docs/runbooks/` | Operational runbooks (VPN/DX failover, regional DR) |
| `docs/diagrams/00-architecture.md` | **Single combined architecture diagram** (whole system, mapped to modules) |
| `docs/diagrams/` | Per-concern Mermaid diagrams (topology, traffic, failover, segmentation, DR) |
| `terraform/modules/` | Reusable modules - networking/VPN are production-grade |
| `terraform/envs/` | Per-region environment composition (`prod-primary`, `prod-dr`) |
| `terraform/global/` | Region-independent resources (DX Gateway, Route 53) |

## Reading order for reviewers

1. `docs/design.md` - the *why*.
2. `docs/diagrams/` - the *shape*.
3. `terraform/modules/vpn` + `terraform/modules/dx` + `terraform/modules/transit-gateway` - the *how* (production code).
4. `docs/threat-model.md`, `docs/cost-estimate.md`, `docs/runbooks/` - operating it.
5. `docs/assumptions.md` - what I had to decide without input.

## What is intentionally NOT here

- **LGTM observability stack as code** - recommended in `docs/observability-roadmap.md`, deliberately not implemented (the CloudWatch baseline ships first; LGTM is phase 2).
- **EKS workloads / ML pipeline code** - `terraform/modules/eks` is a network-focused skeleton.
- **Live state backend / real account IDs / real DX connection ID** - placeholders documented in `docs/assumptions.md`.
