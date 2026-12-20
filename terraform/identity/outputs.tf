output "authorization_flow_id" {
  value = data.authentik_flow.default_authorization.id
}

output "signing_key_id" {
  value = data.authentik_certificate_key_pair.default.id
}

output "oidc_scope_mapping_ids" {
  value = data.authentik_property_mapping_provider_scope.oidc.ids
}

output "vault_admins_group_id" {
  value = authentik_group.vault_admins.id
}

output "vault_oidc_accessor" {
  value = vault_jwt_auth_backend.oidc.accessor
}
