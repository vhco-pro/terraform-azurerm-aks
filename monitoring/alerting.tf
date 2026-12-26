# # Alerting Setup with AMA ( Managed Prometheus )


# resource "azurerm_monitor_alert_prometheus_rule_group" "default-alert_prometheus_rule_group_cluster" {
#   count               = var.data_collection_enabled ? 1 : 0
#   name                = "MSProm-${local.cluster_name}-cluster-alerts"
#   location            = var.resource_group.location
#   resource_group_name = var.resource_group.name
#   cluster_name        = azurerm_kubernetes_cluster.cluster.name
#   description         = "This prometheus alert group defines a default baseline for all Cluster Alerts generated in Azure Kubernetes Service Clusters"
#   rule_group_enabled  = true
#   interval            = "PT1M"
#   scopes              = [local.monitor_workspace_id, azurerm_kubernetes_cluster.cluster.id]

#   # Loop through the alert rules defined in locals
#   dynamic "rule" {
#     for_each = local.alert_rules_cluster
#     content {
#       alert      = rule.value.name
#       enabled    = true
#       expression = rule.value.expression
#       for        = rule.value.for
#       severity   = rule.value.severity

#       action {
#         action_group_id = rule.value.action_group_id
#       }

#       alert_resolution {
#         auto_resolved   = true
#         time_to_resolve = rule.value.time_to_resolve
#       }

#       annotations = rule.value.annotations
#       labels = {
#         severity = "warning"
#         cluster  = local.cluster_name
#       }
#     }

#   }
#   tags = merge(var.resource_group.tags, var.custom_tags, {
#     managed-by = "terraform"
#     scope = "Cluster"
#   })
# }


# resource "azurerm_monitor_alert_prometheus_rule_group" "default-alert_prometheus_rule_group_node" {
#   count               = var.data_collection_enabled ? 1 : 0
#   name                = "MSProm-${local.cluster_name}-node-alerts"
#   location            = var.resource_group.location
#   resource_group_name = var.resource_group.name
#   cluster_name        = azurerm_kubernetes_cluster.cluster.name
#   description         = "This prometheus alert group defines a default baseline for all Node Alerts generated in Azure Kubernetes Service Clusters"
#   rule_group_enabled  = true
#   interval            = "PT1M"
#   scopes              = [local.monitor_workspace_id, azurerm_kubernetes_cluster.cluster.id]

#   # Loop through the alert rules defined in locals
#   dynamic "rule" {
#     for_each = local.alert_rules_node
#     content {
#       alert      = rule.value.name
#       enabled    = true
#       expression = rule.value.expression
#       for        = rule.value.for
#       severity   = rule.value.severity

#       action {
#         action_group_id = rule.value.action_group_id
#       }

#       alert_resolution {
#         auto_resolved   = true
#         time_to_resolve = rule.value.time_to_resolve
#       }

#       annotations = rule.value.annotations
#       labels = {
#         severity = "warning"
#         cluster  = local.cluster_name
#       }
#     }


#   }
#   tags = merge(var.resource_group.tags, var.custom_tags, {
#     managed-by = "terraform"
#     scope = "Node"
#   })
# }

# resource "azurerm_monitor_alert_prometheus_rule_group" "default-alert_prometheus_rule_group_pod" {
#   count               = var.data_collection_enabled ? 1 : 0
#   name                = "MSProm-${local.cluster_name}-pod-alerts"
#   location            = var.resource_group.location
#   resource_group_name = var.resource_group.name
#   cluster_name        = azurerm_kubernetes_cluster.cluster.name
#   description         = "This prometheus alert group defines a default baseline for all Pod Alerts generated in Azure Kubernetes Service Clusters"
#   rule_group_enabled  = true
#   interval            = "PT1M"
#   scopes              = [local.monitor_workspace_id, azurerm_kubernetes_cluster.cluster.id]

#   # Loop through the alert rules defined in locals
#   dynamic "rule" {
#     for_each = local.alert_rules_pod
#     content {
#       alert      = rule.value.name
#       enabled    = true
#       expression = rule.value.expression
#       for        = rule.value.for
#       severity   = rule.value.severity

#       action {
#         action_group_id = rule.value.action_group_id
#       }

#       alert_resolution {
#         auto_resolved   = true
#         time_to_resolve = rule.value.time_to_resolve
#       }

#       annotations = rule.value.annotations
#       labels = {
#         severity = "warning"
#         cluster  = local.cluster_name
#       }
#     }

#   }
#   tags = merge(var.resource_group.tags, var.custom_tags, {
#     managed-by = "terraform"
#     scope = "Pod"
#   })
# }