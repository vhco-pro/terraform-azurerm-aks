# Workload/Target Cluster Example
# This cluster is managed by ArgoCD running in the management cluster

# Data sources for existing resources
data "azurerm_log_analytics_workspace" "law" {
  name                = var.log_analytics_workspace_name
  resource_group_name = var.log_analytics_resource_group_name
}

# Key Vault for storing cluster secrets (declarative onboarding)
data "azurerm_key_vault" "argocd" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group_name
}

# SSH key for cluster access
resource "tls_private_key" "key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Resource Group
module "resource_group" {
  source = "git::https://github.com/vhco-pro/terraform-azurerm-resource-group.git?ref=v0.1.0"

  location    = "westeurope"
  environment = "development"
  project     = "app1"
  contact     = "app-team@example.com"
  repo_name   = "platform"
  repo_path   = "terraform/development/app1"
}

# Workload AKS Cluster managed by ArgoCD
module "aks_workload" {
  source = "../../.."

  # Basic Configuration
  project_name    = "app1"
  environment     = "development"
  cluster_version = var.cluster_version

  # Target Cluster Configuration (managed by ArgoCD)
  is_mgmt_cluster = false # This cluster is managed by ArgoCD

  # ArgoCD Workload Identity Configuration
  # This is the principal ID of the ArgoCD server's managed identity from the mgmt cluster
  argocd_server_wi = {
    enabled      = true
    principal_id = var.argocd_identity_principal_id
    client_id    = var.argocd_identity_client_id
  }

  # Declarative Onboarding
  # Set to true to output cluster details to Key Vault instead of creating cluster secret
  declarative_onboarding = true

  # Key Vault configuration for storing cluster secrets
  key_vault_config = {
    expiration_date     = var.registration_expiration_date
    name                = data.azurerm_key_vault.argocd.name
    resource_group_name = data.azurerm_key_vault.argocd.resource_group_name
  }

  # Resource Group (from module)
  resource_group = module.resource_group.resource_group

  # Networking Configuration
  networking = {
    subnet_name          = var.subnet_name
    resource_group_name  = var.network_resource_group_name
    virtual_network_name = var.virtual_network_name
    network_plugin       = "azure"
    network_policy       = "calico"
    service_cidr         = "192.168.1.0/24"
    dns_service_ip       = "192.168.1.10"
  }

  # Default Node Pool
  default_node_pool = {
    node_count   = 2
    max_pods     = 30
    os_disk_size = 30
    vm_size      = "Standard_D2s_v3"
    os_disk_type = "Ephemeral"
    name         = "system"
  }

  # Auto-scaling for default node pool
  auto_scaler = {
    min_count = 2
    max_count = 5
  }

  # Linux Profile for SSH access
  linux_profile = {
    admin_username = "azureuser"
    ssh_key        = tls_private_key.key.public_key_openssh
  }

  # Monitoring
  log_analytics_workspace_resource_id = data.azurerm_log_analytics_workspace.law.id

  # Use default load balancer for outbound traffic (no user-defined routing)
  use_route_table = false

  # Private Cluster Configuration (optional)
  enable_private_cluster  = true
  enable_private_dns_zone = true

  # Admin groups for cluster access (empty for now, add Azure AD group object IDs as needed)
  admin_group_object_ids = []

  # Optional: Azure AD RBAC for namespace-scoped access
  azuread_rbac = var.azuread_rbac

  # Optional: Workload Autoscaler Profile
  workload_autoscaler_profile = {
    keda_enabled                    = true
    vertical_pod_autoscaler_enabled = false
  }

  # Tags
  custom_tags = {
    managed-by  = "argocd"
    application = "app1"
  }
}

# Outputs
output "workload_cluster_name" {
  value = module.aks_workload.cluster_name
}

output "workload_cluster_id" {
  value = module.aks_workload.id
}

output "workload_oidc_issuer_url" {
  value = module.aks_workload.oidc_issuer_url
}

output "workload_api_server_url" {
  value = module.aks_workload.aks_cluster_api_server_url
}
