# Management Cluster Example

This example demonstrates how to create a **management AKS cluster** that hosts ArgoCD. This cluster will manage other target/workload clusters using GitOps.

## Overview

A management cluster is configured with:
- `is_mgmt_cluster = true` - Indicates this cluster hosts ArgoCD
- Appropriate node pools for running ArgoCD and related workloads
- Network configuration for managing other clusters

## Prerequisites

1. Azure subscription with appropriate permissions
2. Existing virtual network and subnet for AKS
3. Existing Log Analytics workspace for monitoring
4. Azure AD group for cluster admins

## Configuration

Supply the variables declared in `variables.tf` through your workspace or local environment:

1. **Resource Group Module**: The public VH & Co module is pinned; set the resource group configuration as needed
2. **Log Analytics Workspace**: Supply the Log Analytics workspace name and resource group variables
3. **Networking**: Supply the subnet, VNet, and resource group variables
4. **Admin Groups**: Replace with your Azure AD group object IDs

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

## Post-Deployment

After the cluster is created:

1. **Access the cluster**:
   ```bash
   az aks get-credentials --resource-group <rg-name> --name <cluster-name>
   ```

2. **Install ArgoCD**:
   ```bash
   kubectl create namespace argocd
   kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
   ```

3. **Configure ArgoCD Service Account** with workload identity annotations (this is handled in your ArgoCD deployment manifests)

## Resources Created

- AKS management cluster with system node pool
- User-assigned managed identity for the cluster
- Network Contributor role assignments
- Optional additional node pool for ArgoCD workloads
- Azure Monitor integration

## Next Steps

After deploying the management cluster and installing ArgoCD:
1. Deploy workload clusters that will be managed by this ArgoCD instance
2. The workload clusters will automatically register with ArgoCD (if using automatic onboarding)
