# Diagram 2 - Routing & DX→VPN failover

End-to-end **BGP**. On-prem advertises `10.0.0.0/16` over **both** DX and VPN; AWS advertises
the VPC/region prefixes back. DX is preferred while healthy; failover is automatic via BGP
withdrawal - no human action and no Terraform apply.

```mermaid
flowchart LR
    subgraph ONPREM["On-prem (ASN 65000)"]
        RTR["Edge routers A/B<br/>local-pref: DX=200, VPN=100<br/>AS-path prepend on VPN"]
    end

    subgraph AWS["AWS"]
        DXGW{{"DX Gateway 64512"}}
        TGW{{"Transit Gateway 64513<br/>ECMP across VPN tunnels"}}
        VPC["VPC route tables<br/>(propagated from TGW)"]
        DXGW --> TGW --> VPC
    end

    RTR == "DX · BGP · preferred (local-pref 200)" ==> DXGW
    RTR -. "VPN A/B · BGP · backup (prepended)" .-> TGW

    classDef hot stroke:#2f855a,stroke-width:3px;
    class RTR,DXGW hot;
```

## Steady state vs. failure - decision logic

```mermaid
flowchart TD
    START(["BGP session state change"]) --> Q1{"DX BGP<br/>session up?"}
    Q1 -- "Yes" --> DXPATH["Forward via Direct Connect<br/>(higher local-pref wins)"]
    Q1 -- "No (withdrawn)" --> Q2{"≥1 VPN tunnel<br/>up?"}
    Q2 -- "Yes" --> VPNPATH["ECMP across live VPN tunnels<br/>(active/active)"]
    Q2 -- "No" --> BLACKHOLE["Connectivity down<br/>→ CloudWatch alarm → SNS page<br/>→ invoke DR runbook if sustained"]

    DXPATH --> MON["Continuous health checks:<br/>TunnelState, DX BGP, BGP route count"]
    VPNPATH --> MON
    MON --> START

    classDef ok fill:#e6f4ea,stroke:#2f855a;
    classDef warn fill:#fef5e7,stroke:#dd6b20;
    classDef bad fill:#fde8e8,stroke:#c53030;
    class DXPATH ok;
    class VPNPATH warn;
    class BLACKHOLE bad;
```

**Convergence:** BGP hold-timer default 90s; tuned to **30s hold / 10s keepalive** so DX→VPN
cutover completes in well under a minute. Tunnels stay **up** (IPsec established) at all times,
so failover is a routing decision, not a tunnel-bring-up - sub-second once BGP reconverges.

**Why dynamic (BGP) over static routing** - see `docs/design.md#routing` for the full
justification (automatic failover, ECMP, zero route-table churn, prefix-level control).
