# Diagram 3 - Network segmentation across the k8s cluster

Defense in depth, four enforcement layers. Traffic from on-prem is inspected centrally
(Network Firewall) before it reaches the workload VPC, then segmented again **inside** EKS by
security-group-per-pod and **default-deny** Kubernetes NetworkPolicies per tier.

```mermaid
flowchart TB
    ONPREM["On-prem clients<br/>10.0.0.0/16"] --> TGW{{"Transit Gateway"}}

    subgraph INSP["Inspection VPC - centralized egress/east-west filtering"]
        NFW["AWS Network Firewall<br/>stateful rules + Suricata IPS<br/>domain allow-list for egress"]
    end
    TGW -->|"all inter-VPC + egress<br/>routed through firewall"| NFW
    NFW --> TGW

    subgraph WORK["Workload VPC 10.10.0.0/16  (private only - no IGW)"]
        direction TB
        subgraph NACL["Subnet tier (NACL boundary per tier)"]
          direction TB
          subgraph EKS["EKS cluster"]
              direction TB
              NSING["ns: ingestion<br/>NetPol: default-deny<br/>SGP: ingest-sg"]
              NSTRAIN["ns: training<br/>NetPol: default-deny<br/>SGP: train-sg (GPU)"]
              NSINFER["ns: inference<br/>NetPol: default-deny<br/>SGP: infer-sg"]
              NSDATA["ns: data-access<br/>NetPol: default-deny<br/>SGP: data-sg"]
          end
        end
        EP["Interface VPC Endpoints<br/>S3/ECR/KMS/STS/CW (PrivateLink)"]
    end

    TGW --> WORK
    NSING -.->|"allow :8080 only"| NSTRAIN
    NSTRAIN -.->|"model artifacts via S3 endpoint"| EP
    NSINFER -.->|"read features via data-sg"| NSDATA
    NSDATA -.->|"KMS/S3 via endpoint only"| EP

    classDef seg fill:#eef2ff,stroke:#4c51bf,stroke-width:1.5px;
    classDef fw fill:#fff5f5,stroke:#c53030,stroke-width:2px;
    class NSING,NSTRAIN,NSINFER,NSDATA seg;
    class NFW,INSP fw;
```

## The four segmentation layers

| Layer | Mechanism | Granularity | Enforced by |
|-------|-----------|-------------|-------------|
| 1. VPC isolation | Separate VPCs + TGW route tables | VPC↔VPC | TGW route-table associations (no transitive spoke↔spoke) |
| 2. Subnet | Network ACLs | Subnet/tier | Stateless allow/deny per tier subnet |
| 3. Instance/ENI | Security groups | Node / ENI | Stateful least-privilege SGs |
| 4. **Pod** | **Security Groups for Pods + NetworkPolicy** | **Pod / namespace** | **VPC CNI SGP + Calico/native default-deny** |

**Default-deny is the baseline at the pod layer:** every namespace ships a
`default-deny-all` NetworkPolicy; flows are then re-opened explicitly (e.g. ingestion→training
on `:8080` only). The `data-access` namespace is the only one permitted to reach the data-store
endpoints, and only via PrivateLink - sensitive data never traverses the public internet.
