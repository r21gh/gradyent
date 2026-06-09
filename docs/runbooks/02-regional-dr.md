# Runbook 02 — Regional disaster recovery (eu-west-1 → eu-central-1)

**Use when:** `eu-west-1` (primary) suffers a **regional** failure — not a connectivity blip
(see runbook 01) and not a single-AZ event (handled by multi-AZ automatically).
**Targets:** RPO ≤ 5 min, RTO ≤ 30 min. **DR model:** warm standby.

## 0. Declare a disaster (gate — don't skip)

Promotion is disruptive and failback is non-trivial. Declare DR only when **all** hold:

- Multiple AZs / region-wide impact in `eu-west-1` confirmed (AWS Health Dashboard + own alarms).
- Not recoverable within RTO by normal means.
- Incident commander authorizes failover.

## 1. Pre-flight (warm standby means most of this is already true)

```bash
# DR network plane should already be UP (it never went down)
aws ec2 describe-transit-gateways --region eu-central-1
# Confirm data replication is current (RPO check)
aws s3api head-bucket --bucket <dr-bucket> --region eu-central-1
aws rds describe-db-instances --region eu-central-1 \
  --query 'DBInstances[].{Id:DBInstanceIdentifier,Status:DBInstanceStatus,Repl:StatusInfos}'
```

Verify replication lag is within RPO before promoting (if lag > 5 min, note potential data loss).

## 2. Promote data tier

```bash
# Promote the cross-region RDS read-replica to standalone primary
aws rds promote-read-replica --db-instance-identifier <dr-replica-id> --region eu-central-1
# S3 CRR target is already a full copy; no promotion needed — flip app config to DR bucket.
```

## 3. Scale compute (warm → full)

```bash
# Scale EKS node groups from minimum to production size
aws eks update-nodegroup-config --region eu-central-1 \
  --cluster-name <dr-cluster> --nodegroup-name <ng> \
  --scaling-config minSize=6,maxSize=20,desiredSize=6
# GitOps reconciles the same manifests at full replica counts (images already cached in DR ECR).
```

## 4. Shift traffic

```bash
# Route 53 failover/weighted record → DR. If health-check based, this is automatic;
# this is the manual override / acceleration.
aws route53 change-resource-record-sets --hosted-zone-id <zone> \
  --change-batch file://failover-to-euc1.json
```

On-prem reaches the DR region over the **same DX** (DX Gateway is associated to both TGWs) and
the VPN backup — no new circuit needed.

## 5. Verify

- App health green from DR endpoints; on-prem↔DR connectivity confirmed (TGW routes active).
- ML pipeline: ingestion resumes, training/inference reachable, data namespace can read store.
- Watch for replication-lag data gaps; reconcile per data-team procedure.

## 6. Failback (planned, after primary recovers)

1. Re-establish replication **in reverse** (eu-central-1 → eu-west-1); let it catch up.
2. Schedule a **maintenance window** — failback is planned, not reactive.
3. Promote eu-west-1, scale it up, shift Route 53 back, scale eu-central-1 back to warm.
4. Post-incident review: actual RPO/RTO vs. target; update this runbook.

## Quarterly DR drill (do NOT wait for a real disaster)

Run steps 1–5 against an isolated test record/namespace each quarter. A warm standby that is
never exercised is a cold standby with extra cost. Record measured RTO/RPO each drill.
