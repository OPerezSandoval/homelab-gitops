# The Authentik side of Vault's OIDC login: provider, application, group, binding.
# Resource blocks were generated with `terraform plan -generate-config-out=...`
# and then cleaned up: hard-coded UUIDs → references, nulls/defaults dropped.

# ---------- Adopt the existing objects ----------

import {
  to = authentik_provider_oauth2.vault
  id = "3" # provider pk, from GET /api/v3/core/applications/vault/
}

import {
  to = authentik_application.vault
  id = "vault" # application slug
}

import {
  to = authentik_group.vault_admins
  id = "a2a13571-d4a4-49e1-815f-2fa6957366bf"
}

# ---------- OIDC provider: the client Vault authenticates as ----------

resource "authentik_provider_oauth2" "vault" {
  name        = "Vault"
  client_type = "confidential"

  # Keep this exact value: changing it would break Vault's login until Vault is
  # updated too. (Terraform will update Vault in the same apply, via the
  # reference in vault.tf, but there's no reason to rotate it.)
  client_id = "mUd0Y64WkdQYrHRZeMK8WMaUF8y4kOizEYy5RDFD"
  # client_secret is omitted on purpose: optional + computed, so Terraform keeps
  # the existing secret instead of generating a new one.

  authorization_flow = data.authentik_flow.default_authorization.id
  invalidation_flow  = data.authentik_flow.default_invalidation.id
  signing_key        = data.authentik_certificate_key_pair.default.id
  property_mappings  = data.authentik_property_mapping_provider_scope.oidc.ids

  allowed_redirect_uris = [
    {
      matching_mode     = "strict"
      redirect_uri_type = "authorization"
      url               = "https://vault.balinese-pentatonic.ts.net/ui/vault/auth/oidc/oidc/callback"
    },
    {
      matching_mode     = "strict"
      redirect_uri_type = "authorization"
      url               = "http://localhost:8250/oidc/callback" # `vault login -method=oidc` from the CLI
    },
  ]

  sub_mode                   = "hashed_user_id" # what Vault's role uses as user_claim = "sub"
  issuer_mode                = "per_provider"   # issuer = .../application/o/vault/
  include_claims_in_id_token = true

  access_code_validity    = "minutes=1"
  access_token_validity   = "minutes=5"
  refresh_token_validity  = "days=30"
  refresh_token_threshold = "hours=1"
  logout_method           = "backchannel"

  # grant_types left unset (optional + computed → keeps current value).
  # TODO: narrow to ["authorization_code", "refresh_token"]; it currently also
  # allows password/implicit/client_credentials, which Vault never uses.
}

# ---------- The application tile that wraps the provider ----------

resource "authentik_application" "vault" {
  name               = "Vault"
  slug               = "vault"
  protocol_provider  = tonumber(authentik_provider_oauth2.vault.id) # id is a string, this field wants a number
  policy_engine_mode = "any"                                        # access if ANY bound policy/group passes
}

# ---------- The group that gates access ----------

resource "authentik_group" "vault_admins" {
  name = "vault-admins"

  # Kept as-is from the import. NOTE: superuser groups make their members full
  # Authentik admins, not just Vault admins. Revisit once it's clear whether
  # this group is how the owner account gets Authentik admin.
  is_superuser = true

  # `users` deliberately not managed here (optional + computed): membership
  # stays a UI decision; Terraform owns the group itself, not who is in it.
}

# ---------- NEW: restrict the Vault app to vault-admins ----------
# No binding existed (found during import, 2026-12-19): every Authentik user
# could log in to Vault and receive the full-admin `admins` policy. Binding a
# group to an application means "only members of this group may access it".

resource "authentik_policy_binding" "vault_admins" {
  target = authentik_application.vault.uuid
  group  = authentik_group.vault_admins.id
  order  = 0
}
