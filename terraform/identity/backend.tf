terraform {
    backend "s3" {
      bucket = "homelab-tfstate"
      key    = "identity/terraform.tfstate"
      region = "auto"

      endpoints = {
        s3 = "https://15ce0a95c78c7875373600cd728620de.r2.cloudflarestorage.com"
      }

      # R2 speaks S3 but isn't AWS: skip the AWS-only checks.
      skip_credentials_validation = true
      skip_region_validation      = true
      skip_requesting_account_id  = true
      skip_metadata_api_check     = true
      skip_s3_checksum            = true
      use_path_style              = true

      use_lockfile = true # a .tflock object prevents two applies at once
    }
  }