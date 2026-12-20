variable "authentik_token" {
  description = "API token for the 'terraform' Authentik service account"
  type        = string
  sensitive   = true
}

provider "authentik" {
  url   = "https://auth.archeflow.com"
  token = var.authentik_token
}

provider "vault" {
  address = "https://vault.balinese-pentatonic.ts.net"
  # Token comes from ~/.vault-token (written by `vault login`).
}