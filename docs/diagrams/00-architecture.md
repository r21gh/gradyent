# Master architecture diagram

One picture of the whole system: on-premises, the hybrid connectivity (Direct Connect primary
with VPN failover), both EU regions with their spoke VPCs and security controls, disaster
recovery, and observability. Each block names the Terraform module that builds it, so this also
works as a map of the code.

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

  %% Hybrid connectivity: Direct Connect primary, dual VPN failover
  RA == "Direct Connect PRIMARY, BGP, MACsec" ==> DXGW
  RA -. "VPN A, 2 IPsec tunnels (failover)" .-> PTGW
  RB -. "VPN B, 2 IPsec tunnels (failover)" .-> PTGW
  DXGW ==> PTGW
  DXGW ==> DTGW

  %% Segmentation inside the primary region
  PTGW --> PINS
  PTGW --> PWRK
  PTGW --> PSHD
  PWRK -. "default route, egress inspected" .-> PNFW
  PEKS --> PEP
  PEP -. "encrypt with" .-> PKMS

  %% DR and cross-region
  PTGW <-. "TGW peering: replication + DR path (global/tgw-peering)" .-> DTGW
  PWRK == "S3 CRR + RDS cross-region replica" ==> DSTACK
  R53 -->|primary healthy| PRIM
  R53 -. "failover" .-> DRR

  %% Observability evolution
  POBS -. "metric stream + log subscription" .-> LGTM["LGTM stack: Loki / Grafana / Tempo / Mimir<br/>roadmap, not implemented"]

  class ONPREM,ML,RA,RB onprem;
  class PRIM,PTGW,PWRK,PSHD,PEKS,PGE,PEP,PKMS,POBS,PSEC primary;
  class DRR,DTGW,DSTACK dr;
  class PINS,PNFW sec;
  class DXGW,R53 glob;
  class LGTM future;
```

## How to read it

- **Thick solid arrows** are the primary data path (Direct Connect). **Dotted arrows** are
  failover or asynchronous paths (VPN, DR replication, the observability roadmap).
- **Colour**: green is on-prem, blue is the active region, red is DR, red-tint is the security
  inspection tier, purple is global/region-independent, grey-dashed is planned-not-built.
- Every box carries its **Terraform module**, so the diagram maps one-to-one onto
  `terraform/modules/*`, `terraform/envs/*`, and `terraform/global/*`.

The earlier diagrams (`01`-`05`) zoom into individual concerns (topology, routing/failover,
k8s segmentation, DR, observability); this one is the single combined view.
