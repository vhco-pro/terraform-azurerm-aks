# Azure Kubernetes Service (AKS) Terraform Module

This Terraform module creates Azure Kubernetes Service (AKS) clusters with standardized naming conventions, tagging, and integrated ArgoCD management for GitOps deployments.

## Overview

The module simplifies the creation of AKS clusters by:

- Creating AKS clusters with customizable node pools and configurations
- Generating standardized resource names based on environment
- Supporting both management and workload cluster configurations
- Integrating with ArgoCD for automated cluster onboarding
- Configuring Azure Workload Identity for secure authentication
- Supporting Azure Monitor and Azure Policy addons
- Applying consistent tags inherited from resource group
- Managing role-based access control (RBAC) with Azure AD integration

## Usage

- [Automated onboarding](./examples.d/automated/) registers the workload cluster from Terraform.
- [Declarative onboarding](./examples.d/declarative/) supplies the connection metadata for the Git and External Secrets Operator path.

The module supports AzureRM 5 and AzureRM 4.81.
All four onboarding examples use AzureRM 5.
The module specifies manual node provisioning to retain its existing system and user node pools.
Read the [AzureRM 5 upgrade guide](https://github.com/hashicorp/terraform-provider-azurerm/blob/v5.16.0/website/docs/guides/5.0-upgrade-guide.html.markdown) before upgrading an existing deployment.

## Development checks

Install the tools in `.tool-versions` and run `scripts/verify.sh`.
Use `git config core.hooksPath .githooks` to check staged Terraform formatting.
After changing the module interface, regenerate this reference with `terraform-docs .`.
The checks initialize the example roots with their committed lockfiles and without an HCP Terraform backend.
The node provisioning test uses mocked providers.

Trivy checks the module and examples. The scoped exceptions for disk encryption and Key Vault metadata expire on 2027-03-31.
Supply `disk_encryption_set_id` for customer-managed disk keys. AKS uses platform-managed keys by default.
The declarative example requires a registration expiry. Set `key_vault_config.expiration_date` to an RFC 3339 timestamp and refresh both entries before it expires.
The two entries contain the API URL and CA certificate. Argo CD authenticates separately using workload identity.

Terraform checks can also be dispatched from GitHub Actions.
The release workflow verifies the default-branch commit before the shared GitVersion workflow tags and publishes it.
Dispatch the release workflow with dry-run enabled to calculate the next version and notes.

## Naming Convention

The module automatically generates resource names using the following pattern:

**AKS Cluster:**
```
{environment}-aks-{cluster_name}
```

**Environment values:**
- `production`
- `acceptance`
- `integration`
- `development`

**Example:** A "platform" cluster in development environment:
- AKS Cluster: `development-aks-platform`

## Features

### Kubernetes Cluster
- Configurable Kubernetes version
- Automatic upgrade channels (stable, rapid, node-image, patch)
- Multiple node pool support (system and user pools)
- Azure CNI or Kubenet networking
- Support for Azure Monitor Container Insights
- Azure Policy integration

### ArgoCD Integration

The module supports two cluster types for ArgoCD GitOps management:

#### Management Cluster (is_mgmt_cluster = true)
- Hosts the ArgoCD control plane
- Creates federated identity credentials for ArgoCD server workload identity
- Manages cluster secrets for target clusters

#### Target/Workload Cluster (is_mgmt_cluster = false)
- Automatically creates cluster secret in management cluster for ArgoCD discovery
- Configures Azure RBAC permissions for ArgoCD workload identity
- Uses `argocd-k8s-auth` with Azure Workload Identity for authentication
- Supports automated cluster onboarding via Terraform

### Authentication

The module uses Azure Workload Identity for secure, keyless authentication:
- No static credentials stored in cluster secrets
- Leverages federated identity credentials
- Automatic token rotation
- RBAC permissions managed via Azure role assignments

### Monitoring and Observability
- Optional Azure Monitor integration for container insights
- Log Analytics workspace integration
- Prometheus metrics collection support

## ArgoCD Cluster Secret Format

For target clusters, the module automatically creates an ArgoCD cluster secret with the following configuration:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: cluster-<cluster-name>
  namespace: argocd
  labels:
    argocd.argoproj.io/secret-type: cluster
type: Opaque
data:
  name: <cluster-name>
  server: <aks-api-server-url>
  config:
    execProviderConfig:
      command: argocd-k8s-auth
      args: ["azure"]
      apiVersion: client.authentication.k8s.io/v1beta1
      env:
        AAD_ENVIRONMENT_NAME: AzurePublicCloud
        AZURE_CLIENT_ID: <workload-identity-client-id>
        AZURE_TENANT_ID: <tenant-id>
        AAD_LOGIN_METHOD: workloadidentity
    tlsClientConfig:
      insecure: false
      caData: <base64-ca-cert>
```

This configuration:
- Uses `argocd-k8s-auth` for Azure authentication
- Leverages Azure Workload Identity for secure, federated authentication
- Automatically retrieves tokens using federated credentials
- Does not require storing static credentials

## Prerequisites

- Terraform >= 1.0
- Azure provider configured
- Existing Resource Group (can be created with the companion resource group module)
- Existing Virtual Network and Subnet (can be created with the companion networking module)
- Azure Workload Identity enabled on the management cluster (for ArgoCD integration)
- ArgoCD installed in the management cluster (for cluster management)
- Appropriate Azure permissions to create AKS clusters and assign roles

## Tags

The module automatically applies tags from the resource group plus:

- All tags from the `resource_group` object
- Custom tags from `custom_tags` variable
- `managed-by`: "terraform"

Tags are applied to:
- AKS Cluster
- Node Pools

## Notes

- The module requires Azure AD integration for RBAC
- Workload Identity must be enabled on the management cluster for ArgoCD integration
- ArgoCD service accounts must have proper annotations for Workload Identity
- When using target clusters, ensure the management cluster's ArgoCD has necessary RBAC permissions
- The cluster secret is created in the ArgoCD namespace of the management cluster
- Azure CNI provides better performance but consumes more IP addresses than Kubenet
- System node pools should be kept separate from user workloads for stability

## Deployment and verification

The four example roots accept their own subscription, network, Log Analytics, cluster version and relevant onboarding settings through variables. They use the local backend by default and the caller's configured Azure authentication. All four examples select private API networking. Use a runner with network reachability to the management cluster when registering workload clusters automatically. Supply the Argo CD identity object ID for Azure role assignment and client ID for application authentication.

Terraform and OpenTofu module mocks cover the declared behavior. `scripts/verify-emulator.sh` tests the supported AKS ARM create, refresh and destroy operations using Floci AZ in its synthetic cluster mode. Floci AZ 0.20.0 does not round-trip the private API, OIDC, node-pool and administration properties, so a desired-state plan proposes replacement. Full idempotency, update coverage, private access and Argo CD sync require further emulator coverage or a real disposable Azure cluster.

## License

[Apache-2.0](LICENSE) · [Source and releases](https://github.com/vhco-pro/terraform-azurerm-aks)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3.0 |
| <a name="requirement_azuread"></a> [azuread](#requirement\_azuread) | >= 3.0.0, < 4.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 4.81.0, < 6.0.0 |
| <a name="requirement_kubernetes"></a> [kubernetes](#requirement\_kubernetes) | >= 2.0.0, < 4.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azuread"></a> [azuread](#provider\_azuread) | >= 3.0.0, < 4.0.0 |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 4.81.0, < 6.0.0 |
| <a name="provider_kubernetes"></a> [kubernetes](#provider\_kubernetes) | >= 2.0.0, < 4.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_key_vault_secret.cluster_api_server_url](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault_secret) | resource |
| [azurerm_key_vault_secret.cluster_ca_cert](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault_secret) | resource |
| [azurerm_kubernetes_cluster.cluster](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/kubernetes_cluster) | resource |
| [azurerm_kubernetes_cluster_node_pool.node_pools](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/kubernetes_cluster_node_pool) | resource |
| [azurerm_role_assignment.argocd_server_role_assignment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.azuread_rbac](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.umi_network_contributor](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.umi_network_contributor_pods](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_user_assigned_identity.user_managed_identity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/user_assigned_identity) | resource |
| [kubernetes_secret_v1.argocd_cluster](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/secret_v1) | resource |
| [azuread_group.groups](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/group) | data source |
| [azurerm_client_config.current](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config) | data source |
| [azurerm_key_vault.argocd](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault) | data source |
| [azurerm_subnet.subnet](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/subnet) | data source |
| [azurerm_subnet.subnet_pods](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/subnet) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_action_group_id"></a> [action\_group\_id](#input\_action\_group\_id) | The Azure resource ID of the Action Group to receive alert notifications from cluster monitoring. Alerts will be sent to the configured notification channels in this Action Group. | `string` | `null` | no |
| <a name="input_admin_group_object_ids"></a> [admin\_group\_object\_ids](#input\_admin\_group\_object\_ids) | List of Azure AD group object IDs that will have cluster admin access via Azure RBAC. Members of these groups will have full administrative permissions on the cluster. | `list(string)` | `[]` | no |
| <a name="input_api_server_authorized_ip_ranges"></a> [api\_server\_authorized\_ip\_ranges](#input\_api\_server\_authorized\_ip\_ranges) | List of authorized IP ranges (CIDR notation) that can access the Kubernetes API server. | `list(string)` | `[]` | no |
| <a name="input_argocd_namespace"></a> [argocd\_namespace](#input\_argocd\_namespace) | Namespace where ArgoCD is deployed | `string` | `"argocd"` | no |
| <a name="input_argocd_server_wi"></a> [argocd\_server\_wi](#input\_argocd\_server\_wi) | Argo CD managed identity object ID for Azure RBAC and optional application client ID for workload identity authentication. | <pre>object({<br/>    enabled      = bool<br/>    principal_id = optional(string)<br/>    client_id    = optional(string)<br/>  })</pre> | <pre>{<br/>  "enabled": false<br/>}</pre> | no |
| <a name="input_auto_scaler"></a> [auto\_scaler](#input\_auto\_scaler) | Configuration for cluster autoscaler on the default node pool. When set, enables automatic scaling between min\_count and max\_count nodes. Set to null to disable autoscaling. | <pre>object({<br/>    min_count = number<br/>    max_count = number<br/>  })</pre> | `null` | no |
| <a name="input_auto_scaler_profile"></a> [auto\_scaler\_profile](#input\_auto\_scaler\_profile) | Advanced configuration for the cluster autoscaler behavior. Controls node balancing, scale-down timing, and utilization thresholds. | <pre>object({<br/>    balance_similar_node_groups      = optional(bool)<br/>    max_graceful_termination_sec     = optional(string)<br/>    scale_down_delay_after_add       = optional(string)<br/>    scale_down_delay_after_failure   = optional(string)<br/>    scale_down_unready               = optional(string)<br/>    scale_down_unneeded              = optional(string)<br/>    scale_down_utilization_threshold = optional(string)<br/>    scan_interval                    = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_automatic_upgrade_channel"></a> [automatic\_upgrade\_channel](#input\_automatic\_upgrade\_channel) | The automatic upgrade channel for the AKS cluster. Valid values: 'none', 'patch', 'stable', 'rapid', 'node-image'. | `string` | `"patch"` | no |
| <a name="input_azuread_rbac"></a> [azuread\_rbac](#input\_azuread\_rbac) | List of Azure AD RBAC role assignments for specific namespaces. Each entry maps an Azure AD group to a Kubernetes role within a namespace. | <pre>list(object({<br/>    namespace = string<br/>    group     = string<br/>    role      = string<br/>  }))</pre> | `[]` | no |
| <a name="input_cluster_version"></a> [cluster\_version](#input\_cluster\_version) | The Kubernetes version to deploy for the AKS cluster (e.g., '1.28.3'). Note: automatic\_upgrade\_channel may update this version automatically. | `string` | n/a | yes |
| <a name="input_csi_blob_driver_enabled"></a> [csi\_blob\_driver\_enabled](#input\_csi\_blob\_driver\_enabled) | Enable the Azure Blob Storage CSI driver for mounting blob containers as volumes in pods. Set to true to enable blob storage support. | `bool` | `null` | no |
| <a name="input_custom_tags"></a> [custom\_tags](#input\_custom\_tags) | Custom tags that can be added to module. | `map(any)` | `{}` | no |
| <a name="input_data_collection_enabled"></a> [data\_collection\_enabled](#input\_data\_collection\_enabled) | Enable Azure Monitor Agent (AMA) data collection for the AKS cluster, providing enhanced monitoring and telemetry capabilities. | `bool` | `true` | no |
| <a name="input_declarative_onboarding"></a> [declarative\_onboarding](#input\_declarative\_onboarding) | Enable declarative onboarding mode - disables automatic cluster secret creation, outputs are stored in Key Vault for external secret management | `bool` | `false` | no |
| <a name="input_default_node_pool"></a> [default\_node\_pool](#input\_default\_node\_pool) | Configuration for the default system node pool. Includes VM size, disk settings, pod capacity, and optional runtime/OS configurations. | <pre>object({<br/>    node_count       = number<br/>    max_pods         = number<br/>    os_disk_size     = number<br/>    vm_size          = string<br/>    os_disk_type     = optional(string)<br/>    name             = optional(string)<br/>    workload_runtime = optional(string)<br/>    os_sku           = optional(string)<br/>  })</pre> | n/a | yes |
| <a name="input_disk_encryption_set_id"></a> [disk\_encryption\_set\_id](#input\_disk\_encryption\_set\_id) | Existing disk encryption set resource ID for customer-managed AKS disk keys. Omit for Azure platform-managed keys. | `string` | `null` | no |
| <a name="input_enable_backup"></a> [enable\_backup](#input\_enable\_backup) | Enable creation of backup storage account for cluster backup and disaster recovery purposes. | `bool` | `false` | no |
| <a name="input_enable_open_service_mesh"></a> [enable\_open\_service\_mesh](#input\_enable\_open\_service\_mesh) | Enable the Open Service Mesh (OSM) add-on for service mesh capabilities in the AKS cluster. | `bool` | `false` | no |
| <a name="input_enable_private_cluster"></a> [enable\_private\_cluster](#input\_enable\_private\_cluster) | Deploy AKS as a private cluster with API server only accessible via private endpoint. When enabled, also enables public FQDN for private cluster. | `bool` | `false` | no |
| <a name="input_enable_private_dns_zone"></a> [enable\_private\_dns\_zone](#input\_enable\_private\_dns\_zone) | Enable system-managed private DNS zone for the private AKS cluster. Only applicable when enable\_private\_cluster is true. | `bool` | `false` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | The environment name (e.g., 'dev', 'staging', 'prod') used for resource naming and tagging. | `string` | n/a | yes |
| <a name="input_extra_node_pools"></a> [extra\_node\_pools](#input\_extra\_node\_pools) | List of additional node pools to create beyond the default system node pool. Each pool can have different VM sizes, disk configurations, and runtime settings. | <pre>list(object({<br/>    node_count       = number<br/>    max_pods         = number<br/>    vm_size          = string<br/>    os_disk_size     = number<br/>    os_disk_type     = optional(string)<br/>    name             = string<br/>    workload_runtime = optional(string)<br/>    os_sku           = optional(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_is_mgmt_cluster"></a> [is\_mgmt\_cluster](#input\_is\_mgmt\_cluster) | Whether this cluster hosts ArgoCD (management cluster) or is managed by ArgoCD (target cluster) | `bool` | `false` | no |
| <a name="input_key_vault_config"></a> [key\_vault\_config](#input\_key\_vault\_config) | Key Vault configuration for declarative onboarding. Required when declarative\_onboarding is true. Cluster secrets (CA cert and API server URL) will be stored in this Key Vault. | <pre>object({<br/>    name                = string<br/>    resource_group_name = string<br/>    expiration_date     = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_linux_profile"></a> [linux\_profile](#input\_linux\_profile) | SSH configuration for Linux node pools. Contains the admin username and SSH public key for node access. | <pre>object({<br/>    admin_username = string<br/>    ssh_key        = string<br/>  })</pre> | n/a | yes |
| <a name="input_local_account_disabled"></a> [local\_account\_disabled](#input\_local\_account\_disabled) | Disable local Kubernetes accounts (admin kubeconfig). When true, forces authentication through Azure AD only, improving security posture. | `bool` | `true` | no |
| <a name="input_log_analytics_workspace_resource_id"></a> [log\_analytics\_workspace\_resource\_id](#input\_log\_analytics\_workspace\_resource\_id) | The Azure resource ID of the Log Analytics workspace for cluster monitoring and diagnostics via the OMS agent add-on. | `string` | n/a | yes |
| <a name="input_network_contributor_definition_id"></a> [network\_contributor\_definition\_id](#input\_network\_contributor\_definition\_id) | The Azure role definition ID for Network Contributor role. | `string` | `"???"` | no |
| <a name="input_networking"></a> [networking](#input\_networking) | Network configuration for the AKS cluster. Specifies subnets, network plugin, network policy, service CIDR, and DNS service IP. Supports overlay mode with pod CIDR 100.64.0.0/16. | <pre>object({<br/>    subnet_name          = string<br/>    subnet_pods_name     = optional(string)<br/>    resource_group_name  = string<br/>    virtual_network_name = string<br/>    network_plugin       = optional(string)<br/>    network_policy       = optional(string)<br/>    service_cidr         = optional(string)<br/>    dns_service_ip       = optional(string)<br/>    load_balancer_sku    = optional(string)<br/>  })</pre> | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | The project name used as a prefix in resource naming conventions to identify resources belonging to this project. | `string` | n/a | yes |
| <a name="input_resource_group"></a> [resource\_group](#input\_resource\_group) | The resource group | <pre>object({<br/>    id       = string<br/>    name     = string<br/>    location = string<br/>    tags     = map(string)<br/>  })</pre> | n/a | yes |
| <a name="input_sequence_number"></a> [sequence\_number](#input\_sequence\_number) | Sequence number used in naming conventions to differentiate multiple instances of the cluster in the same environment. | `string` | `"01"` | no |
| <a name="input_use_route_table"></a> [use\_route\_table](#input\_use\_route\_table) | Use Azure route table for egress (userDefinedRouting) instead of load balancer. When true, sets outbound\_type to 'userDefinedRouting', typically used with Azure Firewall or NVA for controlled egress. | `bool` | `true` | no |
| <a name="input_workload_autoscaler_profile"></a> [workload\_autoscaler\_profile](#input\_workload\_autoscaler\_profile) | Configuration for workload autoscaling features. keda\_enabled enables KEDA (Kubernetes Event-driven Autoscaling) for event-driven scaling. vertical\_pod\_autoscaler\_enabled enables VPA for right-sizing pod resource requests. | <pre>object({<br/>    keda_enabled                    = optional(bool)<br/>    vertical_pod_autoscaler_enabled = optional(bool)<br/>  })</pre> | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_aks_cluster_api_server_url"></a> [aks\_cluster\_api\_server\_url](#output\_aks\_cluster\_api\_server\_url) | The Kubernetes API server endpoint URL for cluster access |
| <a name="output_argocd_workload_identity_client_id"></a> [argocd\_workload\_identity\_client\_id](#output\_argocd\_workload\_identity\_client\_id) | The client ID of the workload identity used by ArgoCD |
| <a name="output_cluster_ca_certificate"></a> [cluster\_ca\_certificate](#output\_cluster\_ca\_certificate) | The base64-encoded cluster CA certificate for TLS verification when connecting to the Kubernetes API server |
| <a name="output_cluster_identity"></a> [cluster\_identity](#output\_cluster\_identity) | The managed identity of the AKS cluster, including principal\_id and tenant\_id for role assignments |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | The name of the AKS cluster |
| <a name="output_id"></a> [id](#output\_id) | The Azure resource ID of the AKS cluster |
| <a name="output_kubelet_identity"></a> [kubelet\_identity](#output\_kubelet\_identity) | The kubelet managed identity used by the cluster nodes, including client\_id, object\_id, and user\_assigned\_identity\_id |
| <a name="output_oidc_issuer_url"></a> [oidc\_issuer\_url](#output\_oidc\_issuer\_url) | The OIDC issuer URL for the cluster, used for workload identity federation and external authentication integrations |
<!-- END_TF_DOCS -->
