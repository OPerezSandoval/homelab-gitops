# Terraform takes over what kubernetes/infra/vault/oidc/setup-oidc.sh did by hand.

# ---------- Adopt the existing objects (one-time; safe to leave in) ----------

import {
  to = vault_policy.admins
  id = "admins"
}

import {
  to = vault_jwt_auth_backend.oidc
  id = "oidc"
}

import {
  to = vault_jwt_auth_backend_role.default
  id = "auth/oidc/role/default"
}

# ---------- The admins policy ----------

resource "vault_policy" "admins" {
  name   = "admins"
  policy = file("${path.module}/../../kubernetes/infra/vault/oidc/admins-policy.hcl")
}


# ---------- The OIDC auth method ----------

resource "vault_jwt_auth_backend" "oidc" {
  type               = "oidc"
  path               = "oidc"
  oidc_discovery_url = "https://auth.archeflow.com/application/o/vault/"
  # Comes straight from the Authentik provider: one source of truth.
  oidc_client_id = authentik_provider_oauth2.vault.client_id
  default_role   = "default"

  # Write-only: sent to Vault, never stored in terraform.tfstate.
  # Bump the version to push a rotated secret.
  oidc_client_secret_wo         = authentik_provider_oauth2.vault.client_secret
  oidc_client_secret_wo_version = 2
}

# ---------- The login role ----------

resource "vault_jwt_auth_backend_role" "default" {
  backend    = vault_jwt_auth_backend.oidc.path
  role_name  = "default"
  role_type  = "oidc"
  user_claim = "sub"

  allowed_redirect_uris = [
    "https://vault.balinese-pentatonic.ts.net/ui/vault/auth/oidc/oidc/callback",
    "http://localhost:8250/oidc/callback",
  ]

  oidc_scopes    = ["openid", "profile", "email"]
  token_policies = [vault_policy.admins.name]
  token_ttl      = 3600 # OIDC logins get 1h Vault tokens
}
