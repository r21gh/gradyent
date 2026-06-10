# Threat Model

Scope: the **network plane** connecting on-prem and AWS, and the controls protecting sensitive
ML data in transit and at the perimeter of compute. Method: STRIDE, with assets, trust
boundaries, threats, and the mitigations implemented (or skeletoned) in this repo.

## Assets

| Asset | Sensitivity |
|-------|-------------|
| Sensitive training/inference data (in transit on-prem↔AWS, at rest in S3/RDS) | **High** |
| Model artifacts & feature store | High |
| KMS key material / data-encryption keys | **Critical** |
| BGP control plane (route advertisements) | High - route hijack = traffic interception |
| Credentials / IAM roles for pipeline | High |
| Network telemetry (flow logs) | Medium |

## Trust boundaries

1. On-prem ↔ AWS (the DX/VPN edge).
2. Internet ↔ AWS (only the inspected NFW egress allow-list; **no** ingress to sensitive VPCs).
3. Inter-VPC (spoke ↔ spoke, mediated by TGW route tables + NFW).
4. Inter-pod / inter-namespace inside EKS.
5. AWS control plane (IAM/KMS/API) ↔ workloads (via PrivateLink only).

## STRIDE analysis

### Spoofing
- **BGP route spoofing / session hijack.** → BGP **MD5/TCP-AO authentication** on DX & VPN
  peers; private ASNs; prefix filters accept only expected on-prem prefixes; AWS-side
  validation. IPsec mutual auth (PSK from Secrets Manager, or certs) for VPN.
- **Workload identity spoofing.** → IRSA (IAM Roles for Service Accounts), IMDSv2 enforced,
  no shared long-lived keys.

### Tampering
- **In-transit modification.** → IPsec (AES-GCM, integrity) on VPN; **MACsec** on DX; TLS for
  app/data. **At rest:** KMS-encrypted, integrity via service-native checks.
- **IaC/state tampering.** → remote state in S3 with versioning + DynamoDB lock + SSE-KMS;
  least-privilege CI role; plan review before apply.

### Repudiation
- **No audit trail.** → CloudTrail (org), VPC Flow Logs (all ENIs) → immutable S3 (object-lock
  capable), GuardDuty findings retained. KMS usage logged.

### Information disclosure
- **Sensitive data on public internet.** → **No IGW/NAT in workload VPC**; PrivateLink-only
  AWS access; egress restricted to NFW domain allow-list; data namespaces isolated.
- **Endpoint over-exposure.** → VPC endpoint policies scope which principals/resources;
  SGs restrict who reaches the endpoint ENIs.
- **Flow-log leakage.** → logs encrypted (KMS), access-controlled, lifecycle to Glacier.

### Denial of service
- **Connectivity loss (DX or VPN).** → dual-path with BGP auto-failover; dual VPN devices;
  alarms → page. **Volumetric:** AWS Shield Standard; no public ingress surface to attack.
- **TGW/endpoint exhaustion.** → CloudWatch alarms on drops/throughput; ECMP spreads load.

### Elevation of privilege
- **Lateral movement after pod compromise.** → **default-deny NetworkPolicies**,
  Security-Groups-for-Pods, namespace/tier isolation, NACL guardrails - a compromised
  ingestion pod cannot reach the data namespace or KMS endpoint.
- **Over-broad IAM/KMS.** → least-privilege key policies and IAM, scoped endpoint policies,
  Security Hub CIS checks to catch drift.

## Residual risks (accepted / flagged)

| Risk | Status |
|------|--------|
| Single DX circuit - outage during DX maintenance falls back to VPN bandwidth | Accepted; dual-DX upgrade documented (`docs/cost-estimate.md`). |
| On-prem security posture | Out of scope of this repo; assumed hardened. |
| Insider threat with KMS admin | Mitigated by key-policy separation + CloudTrail; not eliminated. |
| Supply-chain (container images) | Out of network scope; ECR scan + signed images recommended in EKS skeleton. |
| Broad NACL rules (Trivy AWS-0102/0105) | Accepted; NACLs are a coarse stateless guardrail. Least privilege is enforced by stateful security groups and the Network Firewall egress allow-list, and there is no internet ingress path. See `.trivyignore`. |
