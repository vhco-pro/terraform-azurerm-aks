output "cluster_name" {
  description = "The name of the AKS cluster"
  value       = azurerm_kubernetes_cluster.cluster.name
}

output "id" {
  description = "The Azure resource ID of the AKS cluster"
  value       = azurerm_kubernetes_cluster.cluster.id
}

output "cluster_identity" {
  description = "The managed identity of the AKS cluster, including principal_id and tenant_id for role assignments"
  value       = azurerm_kubernetes_cluster.cluster.identity
}

output "kubelet_identity" {
  description = "The kubelet managed identity used by the cluster nodes, including client_id, object_id, and user_assigned_identity_id"
  value       = azurerm_kubernetes_cluster.cluster.kubelet_identity
}

output "oidc_issuer_url" {
  description = "The OIDC issuer URL for the cluster, used for workload identity federation and external authentication integrations"
  value       = azurerm_kubernetes_cluster.cluster.oidc_issuer_url
}

output "cluster_ca_certificate" {
  description = "The base64-encoded cluster CA certificate for TLS verification when connecting to the Kubernetes API server"
  value       = azurerm_kubernetes_cluster.cluster.kube_config[0].cluster_ca_certificate
  sensitive   = true
}

output "aks_cluster_api_server_url" {
  description = "The Kubernetes API server endpoint URL for cluster access"
  # The provider marks the whole kubeconfig sensitive. This output exposes only its endpoint.
  value = nonsensitive(azurerm_kubernetes_cluster.cluster.kube_config[0].host)
}

# ArgoCD Integration Outputs
# Note: Federated credential is not created in this module - managed separately
# output "argocd_federated_credential_id" {
#   description = "The ID of the federated credential created for ArgoCD integration"
#   value       = var.is_mgmt_cluster ? null : try(azurerm_federated_identity_credential.argocd_target[0].id, null)
# }

output "argocd_workload_identity_client_id" {
  description = "The client ID of the workload identity used by ArgoCD"
  value       = var.argocd_server_wi.client_id
}
