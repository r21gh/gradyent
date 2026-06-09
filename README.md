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

## Architecture

The whole system in one view: on-prem, the hybrid connectivity, both EU regions with their
spokes and controls, DR, and observability. Each block is labelled with the Terraform module
that builds it, so it doubles as a map of the code. Full version and the per-concern diagrams
are in [`docs/diagrams/`](docs/diagrams/00-architecture.md).

```mermaid
flowchart TB
  classDef onprem fill:#e6f4ea,stroke:#2f855a,color:#1a202c;
  classDef primary fill:#dceefb,stroke:#2b6cb0,color:#1a202c;
  classDef dr fill:#fde8e8,stroke:#c53030,color:#1a202c;
  classDef sec fill:#fff5f5,stroke:#c53030,color:#1a202c;
  classDef glob fill:#faf5ff,stroke:#6b46c1,color:#1a202c;
  classDef future fill:#edf2f7,stroke:#718096,color:#1a202c,stroke-dasharray:5 5;

  subgraph ONPREM["On-premises data center | 10.0.0.0/16 | ASN 65000"]
    ML["ML data stores"]
    RA["Edge router A"]
    RB["Edge router B"]
    ML --- RA
    ML --- RB
  end

  subgraph AWS["AWS (EU only)"]
    DXGW{{"Direct Connect Gateway | ASN 64512<br/>module: dx (global/dx-gateway)"}}

    subgraph PRIM["eu-west-1 PRIMARY active | envs/prod-primary -> module: region"]
      PTGW{{"Transit Gateway hub | ASN 64513<br/>route tables: hub / spokes / onprem<br/>module: transit-gateway"}}
      subgraph PINS["Inspection VPC 10.11.0.0/16"]
        PNFW["Network Firewall<br/>default-deny egress allow-list<br/>module: firewall"]
      end
      subgraph PWRK["Workload VPC 10.10.0.0/16 (private)"]
        PEKS["EKS, private subnets, 3 AZ<br/>ns: ingestion / training / inference / data<br/>default-deny NetworkPolicy + SG-for-pods<br/>module: networking + eks"]
        PGE["S3 / DynamoDB gateway endpoints"]
      end
      subgraph PSHD["Shared-services VPC 10.12.0.0/16"]
        PEP["Interface endpoints, PrivateLink<br/>module: endpoints"]
      end
      PKMS["KMS CMKs, one per data domain<br/>module: kms"]
      POBS["Flow logs + alarms + dashboard + SNS<br/>module: observability"]
      PSEC["GuardDuty + Security Hub + Config + CloudTrail<br/>EBS default encryption + account baseline<br/>module: security"]
    end

    subgraph DRR["eu-central-1 DR warm standby | envs/prod-dr -> module: region"]
      DTGW{{"Transit Gateway hub | ASN 64514"}}
      DSTACK["Mirror of primary at min scale:<br/>inspection 10.21/16, workload 10.20/16, shared 10.22/16"]
      DTGW --- DSTACK
    end

    R53{{"Route 53 health-checked failover<br/>module: global/route53"}}
  end

  RA == "Direct Connect PRIMARY, BGP, MACsec" ==> DXGW
  RA -. "VPN A, 2 IPsec tunnels (failover)" .-> PTGW
  RB -. "VPN B, 2 IPsec tunnels (failover)" .-> PTGW
  DXGW ==> PTGW
  DXGW ==> DTGW

  PTGW --> PINS
  PTGW --> PWRK
  PTGW --> PSHD
  PWRK -. "default route, egress inspected" .-> PNFW
  PEKS --> PEP
  PEP -. "encrypt with" .-> PKMS

  PTGW <-. "TGW peering: replication + DR path (global/tgw-peering)" .-> DTGW
  PWRK == "S3 CRR + RDS cross-region replica" ==> DSTACK
  R53 -->|primary healthy| PRIM
  R53 -. "failover" .-> DRR

  POBS -. "metric stream + log subscription" .-> LGTM["LGTM stack: Loki / Grafana / Tempo / Mimir<br/>roadmap, not implemented"]

  class ONPREM,ML,RA,RB onprem;
  class PRIM,PTGW,PWRK,PSHD,PEKS,PGE,PEP,PKMS,POBS,PSEC primary;
  class DRR,DTGW,DSTACK dr;
  class PINS,PNFW sec;
  class DXGW,R53 glob;
  class LGTM future;
```

- **Primary path:** Direct Connect. **Failover:** dual Site-to-Site VPN (active/active, 4 tunnels, ECMP).
- **Routing:** dynamic **BGP** end to end - DX preferred via `local-pref`, VPN withdraws/advertises automatically on failure.
- **Two EU regions:** `eu-west-1` (primary) ↔ `eu-central-1` (DR), TGW-peered, **warm-standby DR**.
- **Security first:** PrivateLink-only access to AWS services, KMS-everywhere, centralized egress inspection (AWS Network Firewall), default-deny k8s NetworkPolicies, GuardDuty/Security Hub/Config.
- **Observability:** CloudWatch metrics/alarms/dashboards + VPC Flow Logs today; **LGTM (Loki/Grafana/Tempo/Mimir)** documented as the next-step evolution.

## Repository layout

| Path | Purpose |
|------|---------|
| [`docs/design.md`](docs/design.md) | Full design: decisions, trade-offs, routing & failover behaviour |
| [`docs/threat-model.md`](docs/threat-model.md) | STRIDE-style threat model and mitigations |
| [`docs/cost-estimate.md`](docs/cost-estimate.md) | Monthly cost estimate + optimization levers |
| [`docs/assumptions.md`](docs/assumptions.md) | Assumptions log (IP plan, ASNs, regions, RPO/RTO) |
| [`docs/observability-roadmap.md`](docs/observability-roadmap.md) | CloudWatch baseline → LGTM migration plan |
| [`docs/runbooks/`](docs/runbooks/) | Operational runbooks (VPN/DX failover, regional DR) |
| [`docs/diagrams/00-architecture.md`](docs/diagrams/00-architecture.md) | **Single combined architecture diagram** (whole system, mapped to modules) |
| [`docs/diagrams/`](docs/diagrams/) | Per-concern Mermaid diagrams (topology, traffic, failover, segmentation, DR) |
| [`terraform/modules/`](terraform/modules/) | Reusable modules - networking/VPN are production-grade |
| [`terraform/envs/`](terraform/envs/) | Per-region environment composition (`prod-primary`, `prod-dr`) |
| [`terraform/global/`](terraform/global/) | Region-independent resources (DX Gateway, Route 53) |

## Reading order for reviewers

1. [`docs/design.md`](docs/design.md) - the *why*.
2. [`docs/diagrams/`](docs/diagrams/) - the *shape*.
3. [`terraform/modules/vpn`](terraform/modules/vpn) + [`terraform/modules/dx`](terraform/modules/dx) + [`terraform/modules/transit-gateway`](terraform/modules/transit-gateway) - the *how* (production code).
4. [`docs/threat-model.md`](docs/threat-model.md), [`docs/cost-estimate.md`](docs/cost-estimate.md), [`docs/runbooks/`](docs/runbooks/) - operating it.
5. [`docs/assumptions.md`](docs/assumptions.md) - what I had to decide without input.

## What is intentionally NOT here

- **LGTM observability stack as code** - recommended in [`docs/observability-roadmap.md`](docs/observability-roadmap.md), deliberately not implemented (the CloudWatch baseline ships first; LGTM is phase 2).
- **EKS workloads / ML pipeline code** - [`terraform/modules/eks`](terraform/modules/eks) is a network-focused skeleton.
- **Live state backend / real account IDs / real DX connection ID** - placeholders documented in [`docs/assumptions.md`](docs/assumptions.md).
