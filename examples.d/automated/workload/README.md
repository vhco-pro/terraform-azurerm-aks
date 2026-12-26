# Workload/Target Cluster Example

This example demonstrates how to create a **workload/target AKS cluster** that is managed by ArgoCD running in a management cluster.

## Overview

A workload cluster is configured with:
- `is_mgmt_cluster = false` - Indicates this cluster is managed by ArgoCD
- ArgoCD workload identity principal ID for authentication
- Automatic cluster secret creation in the management cluster (default) OR declarative onboarding via Key Vault

## Prerequisites

1. Azure subscription with appropriate permissions
2. **Deployed management cluster with ArgoCD** (see `../mgmt` example)
3. ArgoCD workload identity client ID from the management cluster
4. Existing virtual network and subnet for AKS
5. Existing Log Analytics workspace for monitoring
6. Azure AD group for cluster admins

## Configuration

Supply the variables declared in `variables.tf` through your workspace or local environment:

1. **Resource Group Module**: The public VH & Co module is pinned; set the resource group configuration as needed
2. **ArgoCD Workload Identity**: Supply both the managed identity object ID (`argocd_identity_principal_id`) and the application client ID (`argocd_identity_client_id`)
3. **Log Analytics Workspace**: Supply the Log Analytics workspace name and resource group variables
4. **Networking**: Supply the subnet, VNet, and resource group variables (use different service CIDR than mgmt cluster)
5. **Admin Groups**: Replace with your Azure AD group object IDs

For the Kubernetes provider in `providers.tf`, update the management cluster details:

```terraform
data "azurerm_kubernetes_cluster" "mgmt" {
  name                = var.management_cluster_name
  resource_group_name = var.management_cluster_resource_group_name
}
```

## What the Module Does Automatically

For automatic onboarding, the module:
1. Creates the AKS workload cluster
2. Grants ArgoCD workload identity `Azure Kubernetes Service RBAC Cluster Admin` role on the cluster
3. Creates the ArgoCD cluster secret in the management cluster's `argocd` namespace
4. Configures the secret with Azure Workload Identity authentication (no static credentials)

## Post-Deployment

After the cluster is created:

1. **Verify in ArgoCD UI**:
   - Login to ArgoCD in the management cluster
   - Navigate to Settings > Clusters
   - The new cluster should appear in the list

2. **Deploy Applications**:
   - Create ArgoCD Application resources pointing to this cluster
