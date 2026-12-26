# AKS Terraform Module Examples

This directory contains minimal viable examples for deploying Azure Kubernetes Service (AKS) clusters using the terraform-azurerm-aks module.

## Example Types

### [Automated Onboarding](./automated/)

Terraform automatically creates the ArgoCD cluster secret in the management cluster.

- **[mgmt/](./automated/mgmt/)** - Management cluster that hosts ArgoCD
- **[workload/](./automated/workload/)** - Workload cluster with automatic registration

**Use When:**
- Quick setup and testing
- Development environments
- Simple deployment workflows

### [Declarative Onboarding](./declarative/)

Cluster connection details stored in Azure Key Vault, ArgoCD cluster secrets managed externally via External Secrets Operator.

- **[mgmt/](./declarative/mgmt/)** - Management cluster that hosts ArgoCD
- **[workload/](./declarative/workload/)** - Workload cluster with declarative onboarding

**Use When:**
- Production environments
- GitOps-aligned workflows
- Need separation between infrastructure and GitOps configuration

## Architecture Overview

```
┌─────────────────────────────────────┐
│   Management Cluster (mgmt)         │
│   ┌─────────────────────────────┐   │
│   │       ArgoCD                │   │
│   │   - Server                  │   │
│   │   - ApplicationSet          │   │
│   │   - Workload Identity       │   │
│   └─────────────────────────────┘   │
│            │                         │
│            │ Manages via             │
│            │ Workload Identity       │
└────────────┼─────────────────────────┘
             │
             ├─────────────────────────┐
             │                         │
             ▼                         ▼
    ┌────────────────┐      ┌────────────────┐
    │ Workload       │      │ Workload       │
    │ Cluster 1      │      │ Cluster 2      │
    │ (app1)         │      │ (app2)         │
    │                │      │                │
    │ Applications:  │      │ Applications:  │
    │ - Frontend     │      │ - API          │
    │ - Backend      │      │ - Database     │
    └────────────────┘      └────────────────┘
```

## Quick Start

Supply each root’s required variables before planning. The roots use the local backend by default and the provider’s configured Azure authentication. Configure your own backend and execution identity when importing them into Stackweaver. Private AKS examples require network reachability to their API endpoints.

### Automated Onboarding

```bash
# Deploy management cluster
cd automated/mgmt/
terraform init && terraform apply

# Install ArgoCD
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Deploy workload cluster
cd ../workload/
terraform init && terraform apply
# Cluster automatically registers with ArgoCD
```

### Declarative Onboarding

```bash
# Deploy management cluster
cd declarative/mgmt/
terraform init && terraform apply

# Install ArgoCD and External Secrets Operator
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
# Install External Secrets Operator (see their docs)

# Deploy workload cluster
cd ../workload/
terraform init && terraform apply

# Create ExternalSecret resource to sync from Key Vault
# (See declarative/workload/README.md for example)
```

## Deployment Modes Comparison

| Feature | Automated | Declarative |
|---------|-----------|-------------|
| Cluster secret creation | Terraform | External Secrets Operator |
| Kubernetes provider needed | Yes (points to mgmt cluster) | No |
| Setup complexity | Simple | Moderate |
| GitOps alignment | Partial | Full |
| Best for | Development/Testing | Production |

## Authentication Methods

The module uses Azure Workload Identity for ArgoCD authentication:

- No static credentials in cluster secrets
- Automatic token rotation via federated identity credentials
- Azure RBAC integration
- Uses `argocd-k8s-auth` plugin

## Common Configuration

### Node Pool Sizing

**System Node Pool** (default_node_pool):
- Minimum: 2 nodes
- Recommended VM: Standard_D4s_v3 or larger
- Use for system pods, monitoring, ArgoCD (mgmt cluster)

**Application Node Pools** (extra_node_pools):
- Size based on workload requirements
- Consider autoscaling for variable loads
- Use node taints/labels for workload isolation

### Network Configuration

Each cluster needs:
- Unique service CIDR (avoid overlap)
- Subnet with sufficient IP space
- Pod subnet (if using CNI overlay)

**Example:**
```terraform
# Management Cluster
service_cidr   = "192.168.0.0/24"
dns_service_ip = "192.168.0.10"

# Workload Cluster 1
service_cidr   = "192.168.1.0/24"
dns_service_ip = "192.168.1.10"

# Workload Cluster 2
service_cidr   = "192.168.2.0/24"
dns_service_ip = "192.168.2.10"
```

### RBAC Configuration

**Azure AD Integration:**
```terraform
admin_group_object_ids = [
  "group-object-id-1"  # Cluster admins
]

azuread_rbac = [
  {
    namespace = "production"
    group     = "Developers-Production"
    role      = "Azure Kubernetes Service RBAC Writer"
  }
]
```

## Customization

### Adding Custom Tags

```terraform
custom_tags = {
  environment   = "production"
  cost-center   = "engineering"
  managed-by    = "argocd"
  team          = "platform"
}
```

### Enabling Features

```terraform
# Enable KEDA for event-driven autoscaling
workload_autoscaler_profile = {
  keda_enabled                    = true
  vertical_pod_autoscaler_enabled = false
}

# Enable blob CSI driver
csi_blob_driver_enabled = true

# Configure auto-scaler
auto_scaler_profile = {
  scale_down_delay_after_add = "10m"
  scale_down_unneeded        = "10m"
}
```

### Multiple Node Pools

```terraform
extra_node_pools = [
  {
    name         = "memory"
    node_count   = 2
    vm_size      = "Standard_E8s_v3"  # Memory optimized
    max_pods     = 50
    os_disk_size = 128
  },
  {
    name         = "gpu"
    node_count   = 1
    vm_size      = "Standard_NC6s_v3"  # GPU
    max_pods     = 30
    os_disk_size = 256
  }
]
```

## Troubleshooting

### Cluster Not Appearing in ArgoCD

Check ArgoCD logs:
```bash
kubectl logs -n argocd deployment/argocd-server --tail=100
```

Verify cluster secret exists (for automatic onboarding):
```bash
kubectl get secret -n argocd cluster-<cluster-name> -o yaml
```

### Terraform Apply Fails

Check prerequisites:
- VNet and subnets exist
- Log Analytics workspace exists
- Sufficient Azure permissions
- Management cluster exists (for workload clusters)

## Best Practices

1. **Separate Environments:** Use different subscriptions or resource groups for prod/non-prod
2. **Network Isolation:** Use separate VNets or subnets per environment
3. **RBAC:** Implement least-privilege access with Azure AD groups
4. **Monitoring:** Always configure Log Analytics and Azure Monitor
5. **Upgrades:** Use automatic upgrade channels for patch management
6. **Backups:** Enable backup for critical clusters
7. **GitOps:** Store all cluster configuration in Git
8. **Secrets:** Use Azure Key Vault or External Secrets Operator

## Cost Optimization

1. **Auto-scaling:** Enable cluster autoscaler to scale down during low usage
2. **Node Sizes:** Right-size VMs for workload requirements
3. **Spot Instances:** Consider spot node pools for non-critical workloads
4. **Reserved Instances:** Purchase RIs for predictable, long-term workloads
5. **Dev Clusters:** Use smaller nodes and scale to zero overnight

## Additional Resources

- [AKS Documentation](https://learn.microsoft.com/en-us/azure/aks/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Azure Workload Identity](https://azure.github.io/azure-workload-identity/)
- [Terraform AzureRM Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
