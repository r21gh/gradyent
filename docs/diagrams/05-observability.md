# Diagram 5 — Observability data flow (CloudWatch baseline → LGTM)

**Phase 1 (implemented):** AWS-native. VPN/DX/TGW metrics → CloudWatch alarms → SNS;
VPC Flow Logs → CloudWatch Logs + S3; one operational dashboard.
**Phase 2 (documented, not built):** ship the same signals into a **LGTM** stack for unified,
multi-cloud, long-retention observability. See `docs/observability-roadmap.md`.

```mermaid
flowchart TB
    subgraph SOURCES["Telemetry sources"]
        VPN["VPN TunnelState / TunnelDataIn-Out"]
        DXM["Direct Connect ConnectionState / BGP"]
        TGWM["Transit Gateway BytesIn/Out, drops"]
        FLOW["VPC Flow Logs (all ENIs)"]
        TM["Traffic Mirroring (on-demand pcap)"]
    end

    subgraph PHASE1["Phase 1 — CloudWatch (IMPLEMENTED)"]
        CWM["CloudWatch Metrics"]
        CWL["CloudWatch Logs"]
        ALARM["CloudWatch Alarms<br/>tunnel down / DX down / drops"]
        DASH["CloudWatch Dashboard<br/>VPN · DX · TGW · flow summary"]
        SNS["SNS → PagerDuty / email / Slack"]
        S3L["S3 (flow-log archive, lifecycle→Glacier)"]
    end

    subgraph PHASE2["Phase 2 — LGTM (ROADMAP, not implemented)"]
        OTEL["OTel Collector / FluentBit / YACE exporter"]
        MIMIR["Mimir (metrics)"]
        LOKI["Loki (flow + app logs)"]
        TEMPO["Tempo (traces)"]
        GRAF["Grafana (unified dashboards + alerting)"]
    end

    VPN --> CWM
    DXM --> CWM
    TGWM --> CWM
    FLOW --> CWL
    FLOW --> S3L
    TM --> S3L
    CWM --> ALARM --> SNS
    CWM --> DASH
    CWL --> DASH

    CWM -. "metric stream" .-> OTEL
    CWL -. "subscription filter" .-> OTEL
    OTEL -.-> MIMIR & LOKI & TEMPO
    MIMIR & LOKI & TEMPO -.-> GRAF

    classDef impl fill:#e6f4ea,stroke:#2f855a,stroke-width:2px;
    classDef road fill:#edf2f7,stroke:#718096,stroke-width:1.5px,stroke-dasharray:5 5;
    class CWM,CWL,ALARM,DASH,SNS,S3L impl;
    class OTEL,MIMIR,LOKI,TEMPO,GRAF road;
```

Phase 1 is the source of truth today; Phase 2 (dashed) is intentionally **not** in the
Terraform. The bridge is a CloudWatch **metric stream** + **log subscription filter** into an
OTel collector, so adopting LGTM later requires no change to the network code.
