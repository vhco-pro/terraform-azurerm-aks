terraform {
  required_version = ">= 1.3.0"


  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = ">=3.0.0,<4.0.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = ">=4.0.0"
    }
  }
}

provider "azurerm" {
  resource_provider_registrations = "legacy"

  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }

  subscription_id = var.subscription_id
}

provider "azuread" {}

# NOTE: For declarative onboarding, the Kubernetes provider is NOT needed
# since the cluster secret is managed externally (via Key Vault + External Secrets Operator)
