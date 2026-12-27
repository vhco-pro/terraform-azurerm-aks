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
4. An existing Key Vault using Azure RBAC. Use a dedicated vault because the ESO identity can read all secrets in it.
5. Permission to create managed identities, federated credentials and the Key Vault role assignment.

## Configuration

Supply the variables declared in `variables.tf` through your workspace or local environment:

1. **Resource Group Module**: The public VH & Co module is pinned; set the resource group configuration as needed
2. **Log Analytics Workspace**: Supply the Log Analytics workspace name and resource group variables
3. **Networking**: Supply the subnet, VNet, and resource group variables
4. **Key Vault**: Set `key_vault_name` and `key_vault_resource_group_name` to the same vault the workload example uses.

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

3. Set the client ID on both Argo CD service accounts from `argocd_identity_client_id`. Use `eso_identity_client_id` for the `external-secrets` service account in the `external-secrets` namespace. Apply the [Argo CD configuration](https://github.com/michielvha/template-argocd/tree/main/manifests/base/argocd) and let Argo CD manage ESO.

## Resources Created

- AKS management cluster with system node pool
- User-assigned managed identity for the cluster
- Network Contributor role assignments
- Optional additional node pool for ArgoCD workloads
- Azure Monitor integration
- Separate federated identities for Argo CD and ESO
- Key Vault Secrets User on the vault for ESO

## Next Steps

Pass `argocd_identity_principal_id` and `argocd_identity_client_id` to the workload example. Once Terraform writes the endpoint and CA to Key Vault, add the cluster overlay in Git. Argo CD syncs the ExternalSecret and ESO creates the cluster Secret.
