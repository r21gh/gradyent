# Observability Roadmap — CloudWatch baseline → LGTM

Two phases. **Phase 1 ships in this repo** (AWS-native). **Phase 2 (LGTM) is recommended and
documented here but deliberately not implemented** — the network code stands on its own, and
LGTM is adopted once the platform team is ready to own a Grafana stack.

## Phase 1 — CloudWatch baseline (IMPLEMENTED)

`terraform/modules/observability` provisions:

- **Metrics & alarms** on the signals that matter for hybrid connectivity:
  - VPN `TunnelState` per tunnel → *any tunnel down* (warn) and *all tunnels down* (critical).
  - Direct Connect `ConnectionState` + BGP state → *DX down* (critical).
  - A **composite alarm** that reports **"degraded — running on VPN"** vs. **"full outage"** so
    on-call knows whether failover already saved them.
  - TGW `PacketDropCount`, throughput; flow-log-derived anomalies.
- **VPC Flow Logs** → CloudWatch Logs (live query) + S3 (archive, lifecycle → Glacier).
- **CloudWatch dashboard**: tunnel-state matrix, DX state, TGW throughput, top talkers.
- **SNS** topic → PagerDuty/email/Slack, severity-routed.
- **Traffic Mirroring** target stub for on-demand packet capture.

Why CloudWatch first: zero new infrastructure to operate, native to every resource here, and
sufficient to meet "VPN tunnel status monitoring, flow logs, dashboards, alerting" on day one.

## Phase 2 — LGTM (ROADMAP, NOT in this repo)

**Goal:** one pane of glass across **AWS + on-prem + Kubernetes**, longer/cheaper retention,
richer alerting and correlation than CloudWatch offers, and no per-dashboard AWS cost.

| LGTM component | Role here |
|----------------|-----------|
| **L**oki | VPC flow logs, NFW logs, app/pod logs (Promtail/FluentBit from EKS + on-prem). |
| **G**rafana | Unified dashboards + alerting; single source of truth across clouds. |
| **T**empo | Distributed traces for the ML pipeline (ingestion→training→inference). |
| **M**imir | Long-term, horizontally-scalable metrics (Prometheus + CloudWatch-sourced). |

### Bridge from Phase 1 (no rework of network code)

```
CloudWatch Metrics ──(Metric Stream / YACE exporter)──┐
CloudWatch Logs ─────(Subscription Filter → Firehose)─┼──► OTel Collector ──► Mimir / Loki / Tempo ──► Grafana
EKS / on-prem ───────(Prometheus + Promtail + OTel SDK)┘
```

- AWS signals reach LGTM via a **CloudWatch metric stream** and a **log subscription filter** —
  both are additive; nothing in `modules/observability` changes.
- Kubernetes and on-prem emit straight to the collectors, finally unifying hybrid telemetry
  that CloudWatch can only see the AWS half of.

### Deployment sketch (when Phase 2 is approved)

- Run **Grafana Mimir/Loki/Tempo** on EKS in the shared-services tier (or **Grafana Cloud** if
  managed is preferred — the same data model either way).
- **Reachability stays private**: collectors and the stack talk over the existing private
  network / PrivateLink — no new public exposure.
- IaC would live in a **separate `terraform/modules/observability-lgtm` + Helm/GitOps**, kept
  out of the network modules so the two concerns version independently.

### Exit criteria to start Phase 2

1. Platform team has capacity to operate Grafana stack (or budget for Grafana Cloud).
2. Multi-cloud / on-prem signal correlation becomes a real need (not just AWS).
3. CloudWatch log/dashboard spend crosses the break-even vs. self-hosted LGTM.

Until those hold, **Phase 1 is the supported observability stack.**
