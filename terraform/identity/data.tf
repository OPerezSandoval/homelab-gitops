# ---------- Authentik built-ins (we reference these, we don't own them) ----------

# The consent screen shown after login ("implicit" = no "Allow?" prompt).
data "authentik_flow" "default_authorization" {
  slug = "default-provider-authorization-implicit-consent"
}

# What runs when a user logs out of an app.
data "authentik_flow" "default_invalidation" {
  slug = "default-provider-invalidation-flow"
}

# The key Authentik signs ID tokens (JWTs) with.
data "authentik_certificate_key_pair" "default" {
  name = "authentik Self-signed Certificate"
}

# The standard OIDC scopes: openid, email, profile.
# "managed" IDs are stable names Authentik gives its built-in objects.
data "authentik_property_mapping_provider_scope" "oidc" {
  managed_list = [
    "goauthentik.io/providers/oauth2/scope-openid",
    "goauthentik.io/providers/oauth2/scope-email",
    "goauthentik.io/providers/oauth2/scope-profile",
  ]
}
