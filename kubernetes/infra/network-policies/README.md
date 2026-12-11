# Network policies

Ingress isolation for every app and infra namespace. Added after the
2026-12-11 n8n probe; ClickUp wdwmbdz0pb item 6.

## Model

Every listed namespace gets the `baseline` component:

| Policy | Effect |
|---|---|
| `default-deny-ingress` | nothing reaches a pod unless another policy allows it |
| `allow-same-namespace` | pods in the namespace can talk to each other (app → its DB, frontend → backend, ArgoCD internals) |
| `allow-from-prometheus` | Prometheus in `monitoring` can scrape |

Then, per namespace, only the cross-namespace paths it actually has:

| Component / policy | Source | Used by |
|---|---|---|
| `from-tailscale` | Tailscale ingress proxies (`tailscale` ns) | every app with a tailnet Ingress |
| `from-cloudflared` | cloudflared (`cloudflare` ns) | the public hostnames in the Cloudflare tunnel config |
| `allow-from-archeflow-site` | archeflow-site nginx (`/api/*` proxy) | n8n |
| `allow-from-external-secrets` | ESO | vault |
| `allow-from-cnpg-operator` | CNPG operator | authentik DB pods |

## Not covered, on purpose

- **kube-system, tailscale, default, kube-public, kube-node-lease, cilium-secrets.**
  The Tailscale proxies take WireGuard traffic straight from the internet
  (UDP); denying it would push every tailnet connection through DERP relays.
- **Traffic from the node itself** (kubelet probes, the API server calling
  admission webhooks, hostNetwork pods such as go2rtc and node-exporter).
  Cilium always allows the local host. With more than one node, webhook calls
  can come from a *remote* node and will need explicit rules.
- **Egress.** Pods can still connect out anywhere. Egress policy is the next phase.

## Rollout

Cilium runs with `policyAuditMode: true` (kubernetes/infra/cilium/app.yaml)
while these are new: nothing is dropped, and what *would* be dropped shows up as:

    kubectl -n kube-system exec ds/cilium -c cilium-agent -- \
      hubble observe --verdict AUDIT --since 24h

Once that is clean for a few days (including the nightly backup jobs), remove
`policyAuditMode` to enforce.

## Adding an app

New namespace: add a directory with a `kustomization.yaml` that sets
`namespace:`, includes `../components/baseline`, plus `../components/from-tailscale`
and/or `../components/from-cloudflared` as needed, and list it in
`manifests/kustomization.yaml`.
