# Terraform

ArgoCD reconciles **Kubernetes objects**. Some configuration lives *inside*
applications, behind their own APIs, where ArgoCD can't see it: Authentik
providers and applications, Vault auth methods and policies, and later Cloudflare
DNS and Tailscale ACLs. Terraform manages that layer, so a rebuilt cluster can be
fully restored from this repo.

```
terraform/
  identity/          ← Authentik + Vault: OIDC login wiring
    versions.tf      ← Terraform + provider version pins
    providers.tf     ← provider config + the authentik_token variable
    backend.tf       ← remote state in Cloudflare R2
    data.tf          ← lookups of Authentik built-ins (flows, signing key, scopes)
    vault.tf         ← Vault: admins policy, oidc auth method, default role
    authentik_vault.tf ← Authentik: Vault provider, application, group, binding
    outputs.tf
```

Nothing under `terraform/` is rendered by kustomize or ArgoCD.

## Running it

Runs happen locally for now. The Mac must be on the tailnet, because Vault is
only reachable there.

```sh
cd terraform/identity

# Vault: the provider reuses the CLI login (~/.vault-token). OIDC tokens last 1h.
export VAULT_ADDR=https://vault.balinese-pentatonic.ts.net
vault login -method=oidc

# Authentik: API token of the `terraform` service account
# (Admin → Directory → Tokens, intent "API Token", non-expiring).
read -rs TF_VAR_authentik_token && export TF_VAR_authentik_token

# R2 state backend: S3-compatible keys, stored in Vault
export AWS_ACCESS_KEY_ID="$(vault kv get -field=access_key_id secret/tfstate-r2)"
export AWS_SECRET_ACCESS_KEY="$(vault kv get -field=secret_access_key secret/tfstate-r2)"

terraform init
terraform plan
terraform apply
```

A healthy tree plans as **No changes**. Anything else is drift: someone changed
the config in a UI, or the code is wrong.

## State

State is stored in the private R2 bucket `homelab-tfstate`, key
`identity/terraform.tfstate`. It is separate from the restic `homelab-backups`
bucket. **State contains secrets.** The Authentik provider stores OIDC client
secrets there, so the bucket must stay private and the R2 token stays scoped to
this one bucket. Local `*.tfstate` files are gitignored.

Locking uses an S3 lock file (`use_lockfile = true`), so two applies can't run at
the same time.

## Conventions

- **Import, don't recreate.** To adopt something that already exists, add an
  `import {}` block, run `terraform plan -generate-config-out=generated.tf`,
  move the cleaned-up resource into the right file, and delete `generated.tf`
  (it is not committed). The adoption is finished when the plan says
  **No changes**.
- **No hard-coded IDs.** Reference data sources and resources instead of
  pasting UUIDs.
- **Secrets never go in `.tf` files.** Pass them in as `TF_VAR_*` environment
  variables, and prefer `ephemeral` blocks plus write-only (`*_wo`) attributes,
  which keep secrets out of state.
- **Provider pins follow the servers.** `goauthentik/authentik` versions track
  Authentik releases. When `kubernetes/infra/authentik/app.yaml` bumps the
  chart, bump the `~> YYYY.M.0` pin in `versions.tf` and run
  `terraform init -upgrade`.
- **Commit `.terraform.lock.hcl`.** Regenerate it for CI platforms with
  `terraform providers lock -platform=darwin_arm64 -platform=linux_amd64`.
