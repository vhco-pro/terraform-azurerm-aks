data "azurerm_subnet" "subnet" {
  name                 = var.networking.subnet_name
  resource_group_name  = var.networking.resource_group_name
  virtual_network_name = var.networking.virtual_network_name
}

data "azurerm_subnet" "subnet_pods" {
  count                = var.networking.subnet_pods_name == null ? 0 : 1
  name                 = var.networking.subnet_pods_name
  resource_group_name  = var.networking.resource_group_name
  virtual_network_name = var.networking.virtual_network_name
}

resource "azurerm_user_assigned_identity" "user_managed_identity" {
  location            = var.resource_group.location
  name                = local.user_managed_identity_name
  resource_group_name = var.resource_group.name

  tags = merge(var.resource_group.tags, var.custom_tags, {
    managed-by = "terraform"
  })
}

resource "azurerm_role_assignment" "umi_network_contributor" {

  principal_id         = azurerm_user_assigned_identity.user_managed_identity.principal_id
  scope                = data.azurerm_subnet.subnet.id
  role_definition_name = "Network Contributor"
}

resource "azurerm_role_assignment" "umi_network_contributor_pods" {
  count = length(data.azurerm_subnet.subnet_pods) > 0 ? 1 : 0

  principal_id         = azurerm_user_assigned_identity.user_managed_identity.principal_id
  scope                = data.azurerm_subnet.subnet_pods[0].id
  role_definition_name = "Network Contributor"
}


data "azuread_group" "groups" {

  for_each     = toset(local.azuread_groups)
  display_name = each.value
}

resource "azurerm_role_assignment" "azuread_rbac" {
  for_each = { for rbac in var.azuread_rbac : "${rbac.group}_${rbac.namespace}" => rbac }

  principal_id         = data.azuread_group.groups[each.value.group].object_id
  scope                = "${azurerm_kubernetes_cluster.cluster.id}/namespaces/${each.value.namespace}"
  role_definition_name = each.value.role
}



# AKS encrypts managed disks with platform keys by default. Customers requiring
# their own keys must supply an existing disk encryption set. Review by 2027-03-31.
#trivy:ignore:AZU-0067:exp:2027-03-31
resource "azurerm_kubernetes_cluster" "cluster" {

  depends_on = [
    azurerm_role_assignment.umi_network_contributor,
    azurerm_role_assignment.umi_network_contributor_pods
  ]
  lifecycle {
    ignore_changes = [
      monitor_metrics,
      default_node_pool[0].node_count,
      default_node_pool[0].upgrade_settings[0].max_surge,
      kubernetes_version,
      microsoft_defender
    ]
  }
  name                = local.cluster_name
  location            = var.resource_group.location
  resource_group_name = var.resource_group.name
  tags = merge(var.resource_group.tags, var.custom_tags, {
    managed-by = "terraform"
  })

  automatic_upgrade_channel = var.automatic_upgrade_channel
  node_resource_group       = local.cluster_worker_nodes_resource_group_name
  kubernetes_version        = var.cluster_version
  dns_prefix                = local.cluster_name
  disk_encryption_set_id    = var.disk_encryption_set_id
  sku_tier                  = null

  default_node_pool {
    node_count           = var.default_node_pool.node_count
    max_count            = var.auto_scaler != null ? var.auto_scaler.max_count : null
    min_count            = var.auto_scaler != null ? var.auto_scaler.min_count : null
    os_disk_size_gb      = var.default_node_pool.os_disk_size
    os_disk_type         = coalesce(var.default_node_pool.os_disk_type, "Ephemeral")
    vnet_subnet_id       = data.azurerm_subnet.subnet.id
    pod_subnet_id        = length(data.azurerm_subnet.subnet_pods) > 0 ? data.azurerm_subnet.subnet_pods[0].id : null
    max_pods             = coalesce(var.default_node_pool.max_pods, 40)
    auto_scaling_enabled = var.auto_scaler != null
    type                 = "VirtualMachineScaleSets"
    name                 = coalesce(var.default_node_pool.name, "general")
    vm_size              = var.default_node_pool.vm_size
    workload_runtime     = coalesce(var.default_node_pool.workload_runtime, "OCIContainer")
    os_sku               = coalesce(var.default_node_pool.os_sku, "Ubuntu")
  }

  linux_profile {
    admin_username = var.linux_profile.admin_username
    ssh_key {
      key_data = var.linux_profile.ssh_key
    }
  }

  network_profile {
    network_plugin      = coalesce(var.networking.network_plugin, "azure")
    network_plugin_mode = "overlay"
    network_policy      = coalesce(var.networking.network_policy, "calico")
    pod_cidrs = [
      "100.64.0.0/16"
    ]
    service_cidr   = coalesce(var.networking.service_cidr, "192.168.0.0/24")
    dns_service_ip = coalesce(var.networking.dns_service_ip, "192.168.0.10")

    outbound_type     = var.use_route_table ? "userDefinedRouting" : "loadBalancer"
    load_balancer_sku = "standard"
  }

  api_server_access_profile {
    authorized_ip_ranges = var.api_server_authorized_ip_ranges
  }

  private_cluster_enabled             = var.enable_private_cluster
  private_cluster_public_fqdn_enabled = var.enable_private_cluster ? true : false
  private_dns_zone_id                 = var.enable_private_cluster && var.enable_private_dns_zone ? "System" : null

  dynamic "auto_scaler_profile" {
    for_each = var.auto_scaler_profile != null ? { a : "b" } : {}
    content {
      balance_similar_node_groups      = coalesce(var.auto_scaler_profile.balance_similar_node_groups, false)
      max_graceful_termination_sec     = coalesce(var.auto_scaler_profile.max_graceful_termination_sec, "600")
      scale_down_delay_after_add       = coalesce(var.auto_scaler_profile.scale_down_delay_after_add, "20m")
      scale_down_delay_after_failure   = coalesce(var.auto_scaler_profile.scale_down_delay_after_failure, "10m")
      scale_down_unready               = coalesce(var.auto_scaler_profile.scale_down_unready, "10m")
      scale_down_unneeded              = coalesce(var.auto_scaler_profile.scale_down_unneeded, "10m")
      scale_down_utilization_threshold = coalesce(var.auto_scaler_profile.scale_down_utilization_threshold, 0.5)
      scan_interval                    = coalesce(var.auto_scaler_profile.scan_interval, "600s")
    }
  }

  // Identity Configuration
  identity {
    type = "UserAssigned"
    identity_ids = [
      azurerm_user_assigned_identity.user_managed_identity.id
    ]
  }

  kubelet_identity {
    #    user_assigned_identity_id = ""
  }

  node_provisioning_profile {
    mode = "Manual"
  }

  role_based_access_control_enabled = true
  oidc_issuer_enabled               = true

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true
    admin_group_object_ids = var.admin_group_object_ids
  }
  local_account_disabled = var.local_account_disabled

  // addons
  open_service_mesh_enabled = var.enable_open_service_mesh
  workload_identity_enabled = true
  azure_policy_enabled      = true
  oms_agent {
    log_analytics_workspace_id = var.log_analytics_workspace_resource_id
  }

  dynamic "workload_autoscaler_profile" {
    for_each = var.workload_autoscaler_profile != null ? { a : "b" } : {}
    content {
      keda_enabled                    = coalesce(var.workload_autoscaler_profile.keda_enabled, false)
      vertical_pod_autoscaler_enabled = coalesce(var.workload_autoscaler_profile.vertical_pod_autoscaler_enabled, false)
    }
  }

  key_vault_secrets_provider {
    secret_rotation_enabled = true
  }

  storage_profile {
    blob_driver_enabled = var.csi_blob_driver_enabled
  }
}


resource "azurerm_kubernetes_cluster_node_pool" "node_pools" {
  for_each = { for node_pool in var.extra_node_pools : node_pool.name => node_pool }

  tags = merge(var.resource_group.tags, var.custom_tags, {
    managed-by = "terraform"
  })

  kubernetes_cluster_id = azurerm_kubernetes_cluster.cluster.id
  name                  = each.value.name
  vm_size               = each.value.vm_size

  node_count      = each.value.node_count
  max_pods        = each.value.max_pods
  os_disk_size_gb = each.value.os_disk_size
  os_disk_type    = each.value.os_disk_type

  workload_runtime = coalesce(each.value.workload_runtime, "OCIContainer")
  os_sku           = coalesce(each.value.os_sku, "Ubuntu")


}
