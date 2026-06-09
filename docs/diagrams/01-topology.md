# Diagram 1 - Physical / logical topology

Hybrid hub-and-spoke. On-prem reaches AWS over **Direct Connect (primary)** and **dual
Site-to-Site VPN (failover)**; a global **Direct Connect Gateway** fans out to a
**Transit Gateway** in each EU region; spoke VPCs attach to the regional hub.

```mermaid
flowchart TB
    subgraph ONPREM["🏢 On-Premises Data Center  (10.0.0.0/16, ASN 65000)"]
        direction TB
        CORE["Core / ML data stores"]
        CGWA["Edge router A"]
        CGWB["Edge router B"]
        CORE --- CGWA
        CORE --- CGWB
    end

    subgraph AWS["☁️ AWS  (EU only)"]
        direction TB
        DXGW{{"Direct Connect Gateway<br/>ASN 64512 (global)"}}

        subgraph PRIM["Region: eu-west-1  (PRIMARY)"]
            direction TB
            TGW1{{"Transit Gateway<br/>ASN 64513 · ECMP"}}
            subgraph P_INSP["Inspection VPC 10.11/16"]
                NFW1["AWS Network Firewall"]
            end
            subgraph P_WORK["Workload VPC 10.10/16"]
                EKS1["EKS - private subnets<br/>3 AZ · default-deny NetPol"]
            end
            subgraph P_SHARED["Shared-svc VPC 10.12/16"]
                EP1["VPC Endpoints<br/>(S3/ECR/KMS/STS/CW/SSM)"]
            end
            TGW1 --- P_INSP
            TGW1 --- P_WORK
            TGW1 --- P_SHARED
        end

        subgraph DR["Region: eu-central-1  (DR · warm standby)"]
            direction TB
            TGW2{{"Transit Gateway<br/>ASN 64514 · ECMP"}}
            subgraph D_INSP["Inspection VPC 10.21/16"]
                NFW2["AWS Network Firewall"]
            end
            subgraph D_WORK["Workload VPC 10.20/16"]
                EKS2["EKS - reduced scale"]
            end
            subgraph D_SHARED["Shared-svc VPC 10.22/16"]
                EP2["VPC Endpoints"]
            end
            TGW2 --- D_INSP
            TGW2 --- D_WORK
            TGW2 --- D_SHARED
        end

        DXGW === TGW1
        DXGW === TGW2
        TGW1 <-. "cross-region peering<br/>(DR replication path)" .-> TGW2
    end

    CGWA == "Direct Connect (PRIMARY)<br/>dedicated, MACsec, BGP" ==> DXGW
    CGWA -- "VPN conn A - 2 tunnels (IPsec)" --> TGW1
    CGWB -- "VPN conn B - 2 tunnels (IPsec)" --> TGW1

    classDef primary fill:#dceefb,stroke:#2b6cb0,stroke-width:2px;
    classDef dr fill:#fde8e8,stroke:#c53030,stroke-width:2px;
    classDef onprem fill:#e6f4ea,stroke:#2f855a,stroke-width:2px;
    class PRIM,TGW1,P_INSP,P_WORK,P_SHARED primary;
    class DR,TGW2,D_INSP,D_WORK,D_SHARED dr;
    class ONPREM,CORE,CGWA,CGWB onprem;
```

**Key points**

- DX is the **primary** bearer; the two VPN connections terminate on **two different on-prem
  routers** (`CGWA`, `CGWB`) for device-level redundancy, not just tunnel redundancy.
- The **TGW is the routing hub** - spokes never peer directly, so segmentation and inspection
  are enforced centrally.
- Cross-region **TGW peering** carries replication/management traffic and becomes the data
  path during regional DR.
