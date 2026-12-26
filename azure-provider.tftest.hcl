mock_provider "azurerm" {
  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg/providers/Microsoft.ContainerService/managedClusters/fixture"
      kube_config = [{
        host                   = "https://cluster.example.invalid"
        cluster_ca_certificate = "Zml4dHVyZS1jYQ=="
        client_certificate     = ""
        client_key             = ""
        password               = ""
        username               = ""
      }]
    }
  }
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/fixture-umi"
      principal_id = "00000000-0000-0000-0000-000000000003"
      client_id    = "00000000-0000-0000-0000-000000000004"
    }
  }
  mock_data "azurerm_client_config" {
    defaults = { tenant_id = "00000000-0000-0000-0000-000000000002" }
  }
  mock_data "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg/providers/Microsoft.Network/virtualNetworks/fixture-vnet/subnets/nodes"
    }
  }
}
mock_provider "azuread" {}
mock_provider "kubernetes" {}

variables {
  cluster_version = "1.34"
  environment     = "development"
  project_name    = "fixture"
  is_mgmt_cluster = true
  use_route_table = false

  default_node_pool = {
    node_count   = 1
    max_pods     = 40
    os_disk_size = 60
    vm_size      = "Standard_D4s_v5"
  }

  linux_profile = {
    admin_username = "fixtureadmin"
    ssh_key        = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDFay3I13lvrcHwgw0qEWA7xWGhE5ZUDI9l0Mjwtikw3UusgEvm0IQZDaTstOux8LK60xcaX7Jm+HPJqJ8jLNfdG7FYEznJjftmaW+8bja4pB449pb/hUyZYM9tav/hFrm38mUTqQelAxYMp9yIqGhLRBMSjk2yvEAEuDY4AiJx/uVIXlutSrfmQJgz36V5K+E1gHNyz6kxJrFyk6nwJ6i52smnwk0yOrhi0DeTVDIVLGr0P2WyQZdNjtvRU+5M4Ar9dH+h4yOXuzOHFJ9nn9iJTMeXswJaRP+WniWB7TdzIfLpn5nlvlxEhj4zCyWx0CQsoWv7eUxD4J+K3Cke8P03"
  }

  networking = {
    subnet_name          = "nodes"
    resource_group_name  = "fixture-rg"
    virtual_network_name = "fixture-vnet"
  }

  resource_group = {
    id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg"
    name     = "fixture-rg"
    location = "westeurope"
    tags     = {}
  }

  log_analytics_workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg/providers/Microsoft.OperationalInsights/workspaces/fixture"
}

run "retains_manual_node_provisioning" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.cluster.node_provisioning_profile[0].mode == "Manual"
    error_message = "AKS must retain manual provisioning for its explicitly configured node pools."
  }
}

run "separates_argocd_identifiers" {
  command = plan
  variables {
    is_mgmt_cluster = false
    argocd_server_wi = {
      enabled      = true
      principal_id = "00000000-0000-0000-0000-000000000005"
      client_id    = "00000000-0000-0000-0000-000000000006"
    }
  }
  assert {
    condition     = azurerm_role_assignment.argocd_server_role_assignment[0].principal_id == "00000000-0000-0000-0000-000000000005" && output.argocd_workload_identity_client_id == "00000000-0000-0000-0000-000000000006"
    error_message = "The tenant principal ID and workload identity client ID must remain distinct."
  }
}

run "declarative_registration_metadata" {
  command = plan
  variables {
    is_mgmt_cluster        = false
    declarative_onboarding = true
    disk_encryption_set_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg/providers/Microsoft.Compute/diskEncryptionSets/fixture"
    key_vault_config = {
      name                = "fixture-vault"
      resource_group_name = "fixture-rg"
      expiration_date     = "2030-01-01T00:00:00Z"
    }
    argocd_server_wi = {
      enabled      = true
      principal_id = "00000000-0000-0000-0000-000000000005"
      client_id    = "00000000-0000-0000-0000-000000000006"
    }
  }
  override_data {
    target = data.azurerm_key_vault.argocd[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture-rg/providers/Microsoft.KeyVault/vaults/fixture-vault"
    }
  }
  assert {
    condition     = length(kubernetes_secret_v1.argocd_cluster) == 0 && azurerm_kubernetes_cluster.cluster.disk_encryption_set_id == var.disk_encryption_set_id
    error_message = "Declarative onboarding leaves the management secret to ESO and honors the disk encryption set."
  }
  assert {
    condition = alltrue([
      for secret in [azurerm_key_vault_secret.cluster_ca_cert[0], azurerm_key_vault_secret.cluster_api_server_url[0]] :
      secret.content_type == "text/plain" && secret.expiration_date == var.key_vault_config.expiration_date
    ])
    error_message = "The endpoint and CA must carry the configured expiry and content type."
  }
}
