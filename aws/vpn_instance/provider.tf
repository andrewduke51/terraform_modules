# provider

provider "aws" {
  profile                  = var.profile
  shared_credentials_files = [var.cred_path]
  region                   = var.default_region
}
