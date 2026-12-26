variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "cluster_version" {
  type        = string
  description = "AKS Kubernetes version supported in the selected region."
}

variable "log_analytics_workspace_name" {
  type        = string
  description = "Existing Log Analytics workspace name."
}

variable "log_analytics_resource_group_name" {
  type        = string
  description = "Resource group of the existing Log Analytics workspace."
}

variable "network_resource_group_name" {
  type        = string
  description = "Resource group containing the network."
}

variable "virtual_network_name" {
  type        = string
  description = "Existing virtual network name."
}

variable "subnet_name" {
  type        = string
  description = "Existing AKS node subnet name."
}

variable "argocd_identity_principal_id" {
  type        = string
  description = "Object (principal) ID of the Argo CD identity used for Azure RBAC."
}

variable "argocd_identity_client_id" {
  type        = string
  description = "Application (client) ID of the Argo CD workload identity."
}

variable "management_cluster_name" {
  type        = string
  description = "Existing Argo CD management cluster name."
}

variable "management_cluster_resource_group_name" {
  type        = string
  description = "Resource group of the Argo CD management cluster."
}

variable "azuread_rbac" {
  type = list(object({
    namespace = string
    group     = string
    role      = string
  }))
  description = "Optional namespace-scoped role grants for your Entra groups."
  default     = []
}
