variable "cluster_version" {
  type        = string
  description = "The Kubernetes version to deploy for the AKS cluster (e.g., '1.28.3'). Note: automatic_upgrade_channel may update this version automatically."
}

# Retained for compatibility with callers that still pass this input.
# tflint-ignore: terraform_unused_declarations
variable "network_contributor_definition_id" {
  type        = string
  default     = "???"
  description = "The Azure role definition ID for Network Contributor role."
}

variable "auto_scaler" {
  type = object({
    min_count = number
    max_count = number
  })
  default     = null
  description = "Configuration for cluster autoscaler on the default node pool. When set, enables automatic scaling between min_count and max_count nodes. Set to null to disable autoscaling."
}

# ArgoCD Integration Variables
variable "is_mgmt_cluster" {
  type        = bool
  default     = false
  description = "Whether this cluster hosts ArgoCD (management cluster) or is managed by ArgoCD (target cluster)"
}

variable "argocd_namespace" {
  type        = string
  default     = "argocd"
  description = "Namespace where ArgoCD is deployed"
}

variable "declarative_onboarding" {
  type        = bool
  default     = false
  description = "Enable declarative onboarding mode - disables automatic cluster secret creation, outputs are stored in Key Vault for external secret management"

  validation {
    condition     = !var.declarative_onboarding || (var.declarative_onboarding && var.key_vault_config != null)
    error_message = "key_vault_config must be provided when declarative_onboarding is true"
  }
}

variable "key_vault_config" {
  type = object({
    name                = string
    resource_group_name = string
    expiration_date     = optional(string)
  })
  default     = null
  description = "Key Vault configuration for declarative onboarding. Required when declarative_onboarding is true. Cluster secrets (CA cert and API server URL) will be stored in this Key Vault."
}

variable "disk_encryption_set_id" {
  description = "Existing disk encryption set resource ID for customer-managed AKS disk keys. Omit for Azure platform-managed keys."
  type        = string
  default     = null
}


variable "azuread_rbac" {
  type = list(object({
    namespace = string
    group     = string
    role      = string
  }))
  default     = []
  description = "List of Azure AD RBAC role assignments for specific namespaces. Each entry maps an Azure AD group to a Kubernetes role within a namespace."
}

variable "default_node_pool" {
  type = object({
    node_count       = number
    max_pods         = number
    os_disk_size     = number
    vm_size          = string
    os_disk_type     = optional(string)
    name             = optional(string)
    workload_runtime = optional(string)
    os_sku           = optional(string)
  })
  description = "Configuration for the default system node pool. Includes VM size, disk settings, pod capacity, and optional runtime/OS configurations."
}


variable "extra_node_pools" {
  type = list(object({
    node_count       = number
    max_pods         = number
    vm_size          = string
    os_disk_size     = number
    os_disk_type     = optional(string)
    name             = string
    workload_runtime = optional(string)
    os_sku           = optional(string)
  }))
  default     = []
  description = "List of additional node pools to create beyond the default system node pool. Each pool can have different VM sizes, disk configurations, and runtime settings."
}

variable "linux_profile" {
  type = object({
    admin_username = string
    ssh_key        = string
  })
  description = "SSH configuration for Linux node pools. Contains the admin username and SSH public key for node access."
}

variable "enable_private_dns_zone" {
  type        = bool
  default     = false
  description = "Enable system-managed private DNS zone for the private AKS cluster. Only applicable when enable_private_cluster is true."
}

variable "enable_private_cluster" {
  type        = bool
  default     = false
  description = "Deploy AKS as a private cluster with API server only accessible via private endpoint. When enabled, also enables public FQDN for private cluster."
}

variable "automatic_upgrade_channel" {
  type        = string
  default     = "patch"
  description = "The automatic upgrade channel for the AKS cluster. Valid values: 'none', 'patch', 'stable', 'rapid', 'node-image'."
}

variable "networking" {
  type = object({
    subnet_name          = string
    subnet_pods_name     = optional(string)
    resource_group_name  = string
    virtual_network_name = string
    network_plugin       = optional(string)
    network_policy       = optional(string)
    service_cidr         = optional(string)
    dns_service_ip       = optional(string)
    load_balancer_sku    = optional(string)
  })
  description = "Network configuration for the AKS cluster. Specifies subnets, network plugin, network policy, service CIDR, and DNS service IP. Supports overlay mode with pod CIDR 100.64.0.0/16."
}

variable "api_server_authorized_ip_ranges" {
  type        = list(string)
  default     = []
  description = "List of authorized IP ranges (CIDR notation) that can access the Kubernetes API server."
}

variable "admin_group_object_ids" {
  type        = list(string)
  default     = []
  description = "List of Azure AD group object IDs that will have cluster admin access via Azure RBAC. Members of these groups will have full administrative permissions on the cluster."
}

variable "resource_group" {
  description = "The resource group"
  type = object({
    id       = string
    name     = string
    location = string
    tags     = map(string)
  })
}

variable "enable_open_service_mesh" {
  type        = bool
  default     = false
  description = "Enable the Open Service Mesh (OSM) add-on for service mesh capabilities in the AKS cluster."
}

variable "auto_scaler_profile" {
  type = object({
    balance_similar_node_groups      = optional(bool)
    max_graceful_termination_sec     = optional(string)
    scale_down_delay_after_add       = optional(string)
    scale_down_delay_after_failure   = optional(string)
    scale_down_unready               = optional(string)
    scale_down_unneeded              = optional(string)
    scale_down_utilization_threshold = optional(string)
    scan_interval                    = optional(string)
  })
  default     = null
  description = "Advanced configuration for the cluster autoscaler behavior. Controls node balancing, scale-down timing, and utilization thresholds."
}


variable "sequence_number" {
  type        = string
  default     = "01"
  description = "Sequence number used in naming conventions to differentiate multiple instances of the cluster in the same environment."
}

variable "environment" {
  type        = string
  description = "The environment name (e.g., 'dev', 'staging', 'prod') used for resource naming and tagging."
}

variable "project_name" {
  type        = string
  description = "The project name used as a prefix in resource naming conventions to identify resources belonging to this project."
}

variable "use_route_table" {
  type        = bool
  default     = true
  description = "Use Azure route table for egress (userDefinedRouting) instead of load balancer. When true, sets outbound_type to 'userDefinedRouting', typically used with Azure Firewall or NVA for controlled egress."
}

variable "log_analytics_workspace_resource_id" {
  type        = string
  description = "The Azure resource ID of the Log Analytics workspace for cluster monitoring and diagnostics via the OMS agent add-on."
}

variable "custom_tags" {
  description = "Custom tags that can be added to module."
  default     = {}
  type        = map(any)
}

variable "workload_autoscaler_profile" {
  type = object({
    keda_enabled                    = optional(bool)
    vertical_pod_autoscaler_enabled = optional(bool)
  })
  default     = null
  description = "Configuration for workload autoscaling features. keda_enabled enables KEDA (Kubernetes Event-driven Autoscaling) for event-driven scaling. vertical_pod_autoscaler_enabled enables VPA for right-sizing pod resource requests."
}

variable "local_account_disabled" {
  type        = bool
  default     = true
  description = "Disable local Kubernetes accounts (admin kubeconfig). When true, forces authentication through Azure AD only, improving security posture."
}

variable "argocd_server_wi" {
  type = object({
    enabled      = bool
    principal_id = optional(string)
    client_id    = optional(string)
  })
  default     = { enabled = false }
  description = "Argo CD managed identity object ID for Azure RBAC and optional application client ID for workload identity authentication."
}

variable "csi_blob_driver_enabled" {
  type        = bool
  default     = null
  description = "Enable the Azure Blob Storage CSI driver for mounting blob containers as volumes in pods. Set to true to enable blob storage support."
}

# Retained for compatibility with callers that still pass this input.
# tflint-ignore: terraform_unused_declarations
variable "enable_backup" {
  type        = bool
  default     = false
  description = "Enable creation of backup storage account for cluster backup and disaster recovery purposes."
}

variable "action_group_id" {
  type        = string
  default     = null
  description = "The Azure resource ID of the Action Group to receive alert notifications from cluster monitoring. Alerts will be sent to the configured notification channels in this Action Group."
}

# Retained for compatibility with callers that still pass this input.
# tflint-ignore: terraform_unused_declarations
variable "data_collection_enabled" {
  type        = bool
  default     = true
  description = "Enable Azure Monitor Agent (AMA) data collection for the AKS cluster, providing enhanced monitoring and telemetry capabilities."
}
