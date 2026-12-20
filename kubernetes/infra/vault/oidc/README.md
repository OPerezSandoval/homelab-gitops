# Vault login via Authentik (OIDC)

Log into Vault (UI + CLI) with your Authentik account, the same SSO pattern used
for ArgoCD, Grafana and Headlamp. Authentik is the IdP at `auth.archeflow.com`;
Vault is reachable on the tailnet at `vault.balinese-pentatonic.ts.net`.

## Managed by Terraform

Vault auth methods are runtime configuration written through the Vault API after
unseal, not Kubernetes objects, so ArgoCD can't reconcile them. They used to be
created by a hand-run script (`setup-oidc.sh`) plus clicking through the
Authentik UI. Both sides are now declared in
[`terraform/identity`](../../../../terraform/identity):

| Side | Resource | File |
|---|---|---|
| Authentik | OAuth2 provider `Vault` (client ID/secret, redirect URIs, scopes) | `authentik_vault.tf` |
| Authentik | Application `vault` | `authentik_vault.tf` |
| Authentik | Group `vault-admins` + policy binding (only members may log in) | `authentik_vault.tf` |
| Vault | Policy `admins` (loaded from `admins-policy.hcl` in this folder) | `vault.tf` |
| Vault | Auth method `oidc/` + role `default` (1h tokens) | `vault.tf` |

The client ID and secret flow directly from the Authentik provider into Vault's
auth config inside one `terraform apply`; nothing is copy-pasted, and
`secret/vault-oidc` in Vault KV is no longer read by anything.

Files here:
- `admins-policy.hcl` — the Vault policy granted to OIDC logins. Edit it here;
  `terraform apply` pushes it.

## Changing or re-creating it

```sh
cd terraform/identity
vault login -method=oidc          # or a root token on a fresh, unsealed Vault
export TF_VAR_authentik_token=... # API token of the Authentik `terraform` service account
terraform plan
terraform apply
```

See `terraform/README.md` for credentials and state.

## Rotating the client secret

Change the secret on the provider in Authentik (or set it in
`authentik_vault.tf`), then bump `oidc_client_secret_wo_version` in `vault.tf`
and apply. The secret is passed as a write-only attribute, so Terraform only
sends it to Vault when that version number changes.

## Testing

- **UI**: open `https://vault.balinese-pentatonic.ts.net`, pick method **OIDC**,
  leave role blank (uses `default`), Sign in → Authentik → back.
- **CLI**: `vault login -method=oidc role=default`

## What each user gets

Everyone who logs in receives the `admins` policy (full operator). Access is
restricted by the `vault-admins` group binding on the Authentik application.
Until December 2026 that binding did not exist, so any Authentik user could log
in. Importing the config into Terraform found that, and Terraform created the
binding. For tiered access later, map Authentik groups → Vault policies via the
role's `groups_claim` and add per-group roles/policies.
