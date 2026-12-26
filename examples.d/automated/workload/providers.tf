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
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "< 4.0.0"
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

# IMPORTANT: For automatic onboarding (declarative_onboarding = false),
# this provider MUST point to the MANAGEMENT cluster where ArgoCD is running,
# not the workload cluster being created.
# The module creates the cluster secret in the management cluster's ArgoCD namespace.

# Get management cluster configuration
data "azurerm_kubernetes_cluster" "mgmt" {
  name                = var.management_cluster_name
  resource_group_name = var.management_cluster_resource_group_name
}

provider "kubernetes" {
  host                   = data.azurerm_kubernetes_cluster.mgmt.kube_config[0].host
  cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.mgmt.kube_config[0].cluster_ca_certificate)
  client_certificate     = base64decode(data.azurerm_kubernetes_cluster.mgmt.kube_config[0].client_certificate)
  client_key             = base64decode(data.azurerm_kubernetes_cluster.mgmt.kube_config[0].client_key)
}
