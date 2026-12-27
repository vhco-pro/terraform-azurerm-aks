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

variable "key_vault_name" {
  type        = string
  description = "Existing Key Vault name for the declarative onboarding metadata."
}

variable "key_vault_resource_group_name" {
  type        = string
  description = "Resource group containing the existing Key Vault."
}
