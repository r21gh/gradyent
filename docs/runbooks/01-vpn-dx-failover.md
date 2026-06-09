# Runbook 01 - Connectivity failover (Direct Connect ↔ VPN)

**Use when:** an alarm fires for DX down, a VPN tunnel down, or on-prem↔AWS reachability loss.
**Audience:** network on-call. **Expected automation:** failover is automatic (BGP); this
runbook is for **confirmation, triage, and the rare manual case.**

## 0. Severity & first signal

| Alarm | Severity | Meaning |
|-------|----------|---------|
| `dx-connection-down` | SEV2 | DX bearer lost - traffic should already be on VPN. |
| `vpn-any-tunnel-down` | SEV3 | One tunnel flapped; capacity/redundancy reduced. |
| `vpn-all-tunnels-down` | SEV1 | **Both** backup paths down - if DX is also down, hard outage. |
| `connectivity-degraded` (composite) | SEV2 | Running on VPN (DX gone) - degraded, not down. |
| `connectivity-outage` (composite) | SEV1 | No path on-prem↔AWS. |

## 1. Confirm what failed (don't trust one signal)

```bash
# DX state and BGP
aws directconnect describe-connections --query 'connections[].connectionState'
aws directconnect describe-virtual-interfaces --query 'virtualInterfaces[].bgpPeers[].bgpStatus'

# VPN tunnel state (per connection)
aws ec2 describe-vpn-connections \
  --query 'VpnConnections[].VgwTelemetry[].{Tunnel:OutsideIpAddress,Status:Status,Routes:AcceptedRouteCount}'

# Is traffic actually flowing? (TGW route table + CloudWatch)
aws ec2 search-transit-gateway-routes --transit-gateway-route-table-id <rtb> \
  --filters Name=state,Values=active
```

Check the **composite alarm** state - it tells you *degraded (on VPN)* vs *outage* directly.

## 2. Expected automatic behaviour (verify, don't fight it)

- **DX failed, VPN healthy →** BGP withdrew DX routes; TGW now forwards over VPN (ECMP).
  Expect higher latency / lower bandwidth but **no outage**. Action: confirm traffic on VPN
  (rising `TunnelDataIn/Out`), raise SEV2, notify, **do not** make changes - let DX recover.
- **One VPN tunnel down, DX healthy →** no data-path impact. Action: SEV3, open ticket with
  carrier/on-prem for the down tunnel; redundancy is reduced until restored.

## 3. Manual intervention (only if automation didn't converge)

1. **VPN tunnel stuck down** - bounce from on-prem side first (IKE/IPsec re-init). If AWS-side
   suspected, check tunnel options/PSK in Secrets Manager; as last resort recreate the tunnel
   via Terraform (`terraform apply` of `modules/vpn` - tunnels are declarative).
2. **DX up but not preferred** - verify on-prem `local-preference` (DX=200) and that VPN
   advertisements are AS-path prepended. Misconfig here makes traffic prefer VPN.
3. **Routes not propagating** - confirm TGW route-table **propagation** is enabled for the
   attachment; check prefix filters aren't dropping the on-prem prefix.

## 4. Total outage (SEV1: DX **and** all VPN down)

1. Page network + on-prem teams simultaneously.
2. Confirm it's not on-prem-side (both CGW devices? power/ISP at colo?).
3. If on-prem edge is the cause and recovery > RTO, **invoke regional DR is *not* the fix**
   (DR is for regional AWS loss, not connectivity) - instead stand up emergency
   **Client/Software VPN** or carrier turn-up; escalate to DX provider.
4. If the workload can run AWS-only temporarily, route users to AWS-hosted endpoints while
   on-prem connectivity is restored.

## 5. Post-incident

- Confirm DX is **primary again** (traffic back on DX, VPN idle) before closing.
- Record convergence time vs. the 30s/10s BGP target; tune if drifted.
- File the down-tunnel/circuit RCA with the carrier.
