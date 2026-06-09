# Design Document - Hybrid Cloud Network Architecture

**Audience:** reviewers and the platform/network team that will operate this.
**Status:** reference design; networking/VPN implemented, compute/ML skeletoned.

---

## 1. Problem & requirements

A data-intensive organization runs ML pipelines over **sensitive** data spanning an
on-premises data center and AWS. The network must deliver:

- High-throughput, **low-latency** on-prem↔cloud connectivity for training/inference.
- **Strict security/compliance** for sensitive data (assume GDPR - EU-only).
- **24/7 reliability** with multi-region disaster recovery.
- Redundant connectivity: **Interconnect primary + VPN failover**, redundant VPN tunnels.

The brief's evaluation priority drives the emphasis below:
**Security (1) > Cost (2) > Operational readiness (3) > Architecture (4) > Code (5) > HA (6) > Docs (7).**

---

## 2. Architecture overview

A **hybrid hub-and-spoke** built on AWS Transit Gateway, replicated across two EU regions.

- **On-prem ↔ AWS:** Direct Connect (primary) + dual Site-to-Site VPN (failover), all BGP.
- **Hub:** one Transit Gateway per region; **Direct Connect Gateway** (global) attaches on-prem
  to both regional hubs; TGWs are **peered** for cross-region traffic and DR.
- **Spokes (per region):** Workload VPC (EKS), Inspection VPC (Network Firewall),
  Shared-services VPC (VPC endpoints, DNS).
- **Regions:** `eu-west-1` primary (active), `eu-central-1` DR (warm standby).

See `docs/diagrams/01-topology.md`. Why hub-and-spoke over VPC peering mesh: peering is
non-transitive and O(n²) to manage; a TGW hub gives transitive routing, **centralized
inspection**, and clean segmentation via route-table associations - and it is the natural
attachment point for both DX Gateway and VPN.

---

## 3. Connectivity

### 3.1 Primary: Direct Connect

- **Dedicated Direct Connect** (1-10 Gbps) terminating on a **Direct Connect Gateway**, which
  associates to the TGW in *both* regions - one circuit, reach to either region.
- **Transit VIF** (required to reach a TGW via DXGW).
- **MACsec** (layer-2 encryption) enabled where the port/location supports it, so even the
  "trusted" private circuit is encrypted in transit (defense in depth - see §4.3).
- Chosen as primary for **consistent low latency, high/dedicated bandwidth, and predictable
  cost** at the data volumes ML training implies (egress over DX is materially cheaper than
  over the internet/VPN).

**Single-circuit caveat & path to full HA.** The brief asks for "Direct Connect primary with
VPN failover," which I implement literally: DX is the single high-bandwidth bearer, VPN is the
backup. For an environment that cannot tolerate the DX maintenance window, the documented
upgrade is a **second DX at a second DX location** (different colo) - the code already targets
a DX *Gateway*, so adding a second connection/VIF is additive. This trade-off (cost vs. the
last 9) is called out in `docs/cost-estimate.md`.

### 3.2 Failover: dual Site-to-Site VPN, active/active

- **2 VPN connections** to **2 independent on-prem CGW devices** → **4 IPsec tunnels** total.
- **ECMP enabled on the TGW**, so when DX is down both connections forward simultaneously
  (active/active) rather than one sitting idle.
- Protects against single-tunnel failure **and** single-on-prem-device failure.
- Tunnels are kept **permanently established** (IKEv2, DPD, tunnel-inside-CIDRs assigned) so
  failover is a pure routing event, not a cold tunnel bring-up.

### 3.3 Routing - why BGP (dynamic), not static  {#routing}

**Decision: dynamic routing with BGP on every path.** Justification:

1. **Automatic failover.** On DX failure the on-prem router withdraws its BGP advertisement;
   AWS immediately reconverges onto the VPN-learned routes. No human, no Terraform apply, no
   static-route edit. Static routing cannot do health-aware failover.
2. **Path preference without hacks.** DX is preferred for the same prefix by combining AWS's
   built-in DX-over-VPN preference on a TGW with on-prem **`local-preference` (DX=200, VPN=100)**
   and **AS-path prepending** on the VPN advertisements. Clean, observable, industry-standard.
3. **ECMP / active-active.** BGP + TGW ECMP load-shares across the VPN tunnels when DX is out.
4. **Zero churn.** New subnets/VPCs propagate automatically; no route-table maintenance as the
   estate grows - critical for an ML platform that adds workloads frequently.
5. **Observability.** BGP session state and received-route counts are first-class CloudWatch
   metrics → alarms (see §6), giving a precise failover signal.

BGP timers tuned to **30s hold / 10s keepalive** for sub-minute convergence. See
`docs/diagrams/02-routing-failover.md`.

**TGW route-table design.** Separate TGW route tables enforce segmentation: the on-prem
attachment and spoke attachments associate/propagate so that (a) on-prem ↔ workload is allowed,
(b) **spoke ↔ spoke is *not* transitive** unless routed through the Inspection VPC, and (c)
egress is steered to Network Firewall. This is where "network segmentation" begins - before
traffic ever reaches a subnet.

---

## 4. Security (priority #1)

Defense in depth across seven layers; least privilege the default at each.

### 4.1 Segmentation across the k8s cluster

Four enforcement layers (full detail + diagram in `docs/diagrams/03-network-segmentation.md`):

1. **VPC isolation** via TGW route tables (no transitive spoke↔spoke).
2. **Subnet NACLs** per tier (stateless guardrail).
3. **Security groups** per ENI/node (stateful least privilege).
4. **Pod-level**: **Security Groups for Pods** (VPC CNI) + **default-deny Kubernetes
   NetworkPolicies** per namespace (ingestion / training / inference / data-access). Flows are
   re-opened explicitly and minimally (e.g. ingestion→training `:8080` only).

Only the `data-access` namespace may reach the data-store endpoints, and only via PrivateLink.

### 4.2 Private-only access to AWS services

- **No Internet Gateway in the workload VPC.** Sensitive paths have no route to the internet.
- **Interface VPC Endpoints (PrivateLink)** for S3 (gateway+interface), ECR, KMS, STS,
  CloudWatch, SSM, Secrets Manager, etc. AWS API traffic never leaves the AWS network.
- Controlled, inspected egress (package mirrors, etc.) only via **Network Firewall** with a
  **domain allow-list** in the Inspection VPC - there is no general internet egress.

### 4.3 Encryption in transit and at rest

| Plane | In transit | At rest |
|-------|-----------|---------|
| On-prem↔AWS | IPsec (VPN, IKEv2/AES-GCM) + **MACsec** (DX) | n/a |
| Intra-AWS | TLS app-layer; endpoints terminate in-VPC | - |
| Data | TLS to S3/RDS via endpoints | **KMS CMKs** - S3 SSE-KMS, EBS, RDS, EKS **secrets envelope encryption** |
| Keys | - | KMS with key rotation; least-privilege key policies |

Customer-managed KMS keys (not AWS-managed) so key policy, rotation, and audit are owned by us.

### 4.4 Detective & compliance controls

- **VPC Flow Logs** on every ENI → CloudWatch + S3 (module `observability`).
- **GuardDuty** (threat detection), **Security Hub** (AWS FSBP + CIS benchmarks),
  **AWS Config** (recorder + managed rules) — all implemented as code in module `security`,
  in both regions.
- **CloudTrail** multi-region trail with log-file validation, KMS-encrypted to its own bucket
  (module `security`, owned by the primary region).
- **Account baseline** (module `security`, primary region): S3 account-level public access
  block, IAM password policy, and EBS encryption-by-default with a customer-managed key.
- A dedicated **audit KMS key** keeps audit-log readers separate from data-key users.
- IMDSv2 enforced, no public IPs on workload ENIs, SGs deny-by-default.

A STRIDE threat model with mitigations is in `docs/threat-model.md`.

---

## 5. Reliability & disaster recovery

- **Multi-AZ** for every subnet tier (3 AZs) and the TGW attachments.
- **Connectivity HA:** DX + dual VPN, BGP failover (§3) - target 99.99%.
- **Regional DR:** **warm standby** in `eu-central-1`. Network plane and endpoints always on;
  EKS at minimum scale; data continuously replicated (**S3 CRR**, **RDS cross-region replica**).
- **Failover automation:** Route 53 **health-checked failover** records shift app traffic;
  CloudWatch alarms → EventBridge → SNS/Lambda for connectivity events.
- **Targets:** **RPO ≤ 5 min, RTO ≤ 30 min** (warm standby). Rationale and the hot/pilot-light
  trade-off in `docs/diagrams/04-dr-failover.md` and `docs/cost-estimate.md`.

Runbooks: `docs/runbooks/01-vpn-dx-failover.md`, `docs/runbooks/02-regional-dr.md`.

---

## 6. Observability

**Phase 1 (implemented, AWS-native)** - see `terraform/modules/observability`:

- **Metrics & alarms:** VPN `TunnelState` (per tunnel), DX `ConnectionState`/BGP, TGW
  bytes/packet-drops. Alarms: *any tunnel down*, *all tunnels down*, *DX down*, *BGP routes = 0*,
  *TGW drops > 0*. Composite alarm distinguishes "degraded (on VPN)" from "outage."
- **Flow logs:** all ENIs → CloudWatch Logs (queryable) + S3 (archive, lifecycle → Glacier).
- **Packet capture:** Traffic Mirroring target/stub for on-demand deep inspection.
- **Dashboard:** single CloudWatch dashboard - tunnel state matrix, DX state, TGW throughput,
  top talkers from flow logs.
- **Alerting:** SNS → PagerDuty/email/Slack; severity split (page vs. notify).

**Phase 2 (roadmap, NOT implemented)** - **LGTM** (Loki, Grafana, Tempo, Mimir). Unifies
AWS + on-prem + k8s signals, longer retention, richer dashboards/alerting, no per-dashboard
AWS cost. Bridged via CloudWatch **metric stream** + **log subscription filter** → OTel
collector, so no rework of the network code. Full plan: `docs/observability-roadmap.md`.

---

## 7. Cost posture (priority #2)

Headline levers (full breakdown in `docs/cost-estimate.md`):

- **Gateway endpoints (S3/DynamoDB) are free** - used wherever possible vs. paid interface
  endpoints; interface endpoints **consolidated** and shared from the Shared-services VPC.
- **Warm standby, not hot** - DR compute runs at minimum scale until promoted.
- **DX for bulk egress** - far cheaper per-GB than internet/VPN at ML data volumes.
- **Flow-log cost control** - aggregation interval + S3 lifecycle to Glacier; sample if needed.
- **Single NAT strategy** is moot - workload VPC has *no* NAT (no internet egress); egress is
  only the inspected allow-list path.
- **Right-size DX** to actual throughput; one circuit unless the availability math justifies two.

---

## 8. Key trade-offs (summary)

| Decision | Chosen | Alternative | Why |
|----------|--------|-------------|-----|
| Hub | Transit Gateway | VPC peering mesh | Transitive routing, central inspection, scales O(n) |
| Routing | BGP dynamic | Static | Auto failover, ECMP, zero churn |
| VPN | 2 conns / 4 tunnels, A/A | 1 conn / 2 tunnels | Survives on-prem device loss, not just tunnel |
| DR | Warm standby | Hot A/A / pilot-light | Best cost-vs-RTO for single-writer ML data |
| Egress | NFW allow-list, no general NAT | Open NAT | Sensitive data, least privilege |
| Endpoints | PrivateLink-only | Public AWS APIs | No public exposure of sensitive paths |
| Observability | CloudWatch now, LGTM later | LGTM immediately | Ship baseline fast; migrate without rework |
| DX | Single circuit + VPN backup | Dual DX | Cost; documented upgrade path |

---

## 9. Implementation map

| Concern | Module | Status |
|---------|--------|--------|
| VPC, subnets, route tables, NACLs | `modules/networking` | ✅ production |
| Transit Gateway, route tables, peering | `modules/transit-gateway` | ✅ production |
| Customer GW, VPN connections, BGP, ECMP | `modules/vpn` | ✅ production |
| DX Gateway, transit VIF, associations | `modules/dx` | ✅ production |
| VPC endpoints (PrivateLink) | `modules/endpoints` | ✅ production |
| Network Firewall, policy, logging | `modules/firewall` | ✅ production |
| KMS CMKs + policies | `modules/kms` | ✅ production |
| Flow logs, alarms, dashboard, SNS | `modules/observability` | ✅ production |
| GuardDuty, Security Hub, Config, CloudTrail, account baseline | `modules/security` | ✅ production |
| EKS + NetworkPolicy/SGP | `modules/eks` | 🟡 network-focused skeleton |
| Composition | `envs/prod-primary`, `envs/prod-dr` | ✅ wires modules per region |
| Global | `global/dx-gateway`, `global/route53`, `global/tgw-peering` | ✅ region-independent |
