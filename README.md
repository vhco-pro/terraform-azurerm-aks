# Azure Kubernetes Service (AKS) Terraform Module

Create an AKS cluster for Argo CD or register a workload cluster with an existing Argo CD installation.

## Architecture

![AKS workload registration. Terraform grants the Argo CD identity access to the workload cluster. It writes the cluster Secret to management AKS directly or stores the endpoint and CA in Key Vault for ESO.](docs/architecture/architecture.svg)

[Editable diagram](docs/architecture/architecture.drawio) · [Source references](docs/architecture/brief.md) · [Argo CD cluster Secret](docs/argocd-cluster-secret.md)

## Usage

- [Automated onboarding](./examples.d/automated/) registers the workload cluster from Terraform.
- [Declarative onboarding](./examples.d/declarative/) supplies the connection metadata for the Git and External Secrets Operator path.

The module supports AzureRM 5 and AzureRM 4.81.
All four onboarding examples use AzureRM 5.
The module specifies manual node provisioning to retain its existing system and user node pools.
Read the [AzureRM 5 upgrade guide](https://github.com/hashicorp/terraform-provider-azurerm/blob/v5.16.0/website/docs/guides/5.0-upgrade-guide.html.markdown) before upgrading an existing deployment.

## Features

| Deployment | Configuration | Who registers the cluster? |
| --- | --- | --- |
| Management | `is_mgmt_cluster = true` | Install Argo CD and configure federation separately. The [declarative management example](examples.d/declarative/mgmt/main.tf) creates the federated credentials in its own root. |
| Automated workload | `is_mgmt_cluster = false` and `declarative_onboarding = false` | Terraform writes the cluster Secret to the management cluster. Point the Kubernetes provider at that cluster. |
| Declarative workload | `is_mgmt_cluster = false` and `declarative_onboarding = true` | Terraform writes the API URL and CA to Key Vault. External Secrets Operator (ESO) creates the Secret from the Git configuration. |

Both workload paths grant **Azure Kubernetes Service RBAC Cluster Admin** on the target cluster to the Argo CD identity's **principal ID**. The **client ID** identifies the application during login. Review the scope before using this role.

### Cluster configuration

- **Network.** Supply an existing resource group, VNet and subnet. The module uses overlay networking with a fixed pod CIDR of `100.64.0.0/16`. Set `enable_private_cluster = true` for a private API, as all four examples do. The module defaults to a public API.
- **Compute.** Configure one system pool and optional user pools. Set `auto_scaler` for the system pool or choose a disk encryption set for customer-managed keys.
- **Identity and monitoring.** The module enables the OIDC issuer, workload identity, Azure RBAC and Azure Policy. Supply an existing Log Analytics workspace for Container Insights.
- **Naming and tags.** A development cluster for `platform` in West Europe with sequence `01` is named `dev-aks-platform-we-01`. Cluster and pool tags combine resource group tags with `custom_tags` and `managed-by = terraform`.

## Verification

Run `scripts/verify.sh` with the tools in [`.tool-versions`](.tool-versions). It checks formatting, generated documentation, examples, lint, secrets and Trivy, and runs Terraform and OpenTofu mock tests. Regenerate the reference with `terraform-docs .` after interface changes.

The [emulator test](scripts/verify-emulator.sh) covers AKS ARM create, refresh and destroy. Floci AZ 0.20.0 omits private API, OIDC, node-pool and administration properties on read. A subsequent plan proposes replacement. Test updates, private access and Argo CD sync in a disposable Azure environment.

The scoped Trivy exceptions for disk encryption and Key Vault metadata expire on 2027-03-31.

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
