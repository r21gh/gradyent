# Diagram 4 — Regional disaster recovery (warm standby)

`eu-west-1` is active; `eu-central-1` runs a **warm standby** — full network plane always on,
compute pre-provisioned at reduced scale, data continuously replicated. DR is a **promotion**,
not a build-from-scratch.

```mermaid
flowchart LR
    subgraph PRIM["eu-west-1 — ACTIVE"]
        direction TB
        P_EKS["EKS — full scale"]
        P_DATA["S3 / RDS / feature store"]
    end
    subgraph DRR["eu-central-1 — WARM STANDBY"]
        direction TB
        D_EKS["EKS — min nodes<br/>(scaled on promote)"]
        D_DATA["S3 (CRR target)<br/>RDS read-replica"]
    end

    P_DATA ==>|"S3 Cross-Region Replication (async)"| D_DATA
    P_DATA ==>|"RDS cross-region read-replica"| D_DATA
    P_EKS -. "GitOps: same manifests,<br/>min replicas" .-> D_EKS

    R53{{"Route 53<br/>health-checked failover record"}}
    R53 -->|"primary (healthy)"| PRIM
    R53 -. "fail over on health-check FAIL" .-> DRR

    classDef act fill:#e6f4ea,stroke:#2f855a,stroke-width:2px;
    classDef stby fill:#fef5e7,stroke:#dd6b20,stroke-width:2px;
    class PRIM,P_EKS,P_DATA act;
    class DRR,D_EKS,D_DATA stby;
```

## Failover sequence (RTO ≤ 30 min, RPO ≤ 5 min)

```mermaid
sequenceDiagram
    autonumber
    participant HC as Route53 Health Check
    participant OPS as On-call / Automation
    participant DR as eu-central-1
    participant DB as RDS replica
    participant DNS as Route53

    HC->>OPS: Primary endpoint unhealthy (3× 30s)
    OPS->>OPS: Confirm regional (not app) outage — runbook gate
    OPS->>DB: Promote read-replica to primary
    OPS->>DR: Scale EKS node groups to production size
    DR-->>OPS: Workloads READY (warm: images cached, infra up)
    OPS->>DNS: Shift weighted/failover record → eu-central-1
    DNS-->>HC: Traffic now served from DR
    Note over OPS,DR: RTO clock stops. Post-incident:<br/>re-establish CRR in reverse, plan failback.
```

**Why warm standby (not hot active/active or pilot-light):**

- **vs. hot/active-active:** ~half the steady-state compute cost; avoids multi-region
  write-consistency complexity for a single-writer ML data store.
- **vs. pilot-light/backup-restore:** network plane, endpoints, and replicated data are
  *already live* in `eu-central-1`, so RTO is minutes (scale + promote + DNS), not hours.
- The **network layer is effectively active/active** — both regions' TGWs and endpoints are
  always up; only the *compute/data tier* is standby. Failover is therefore low-risk.
