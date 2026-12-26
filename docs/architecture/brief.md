# Azure Kubernetes Service

Source revision `406c981d2827edd16c17b3aed9fd74b9a6ac8648`. The view shows deployment inputs, ownership and the path to the workload API.

| ID | Label | Parent ID | Status | Evidence |
| --- | --- | --- | --- | --- |
| network | Existing network | 1 | documented | main.tf:1–12, 118–143 |
| aks | Workload cluster | 1 | documented | main.tf:56–204 |
| logs | Log Analytics | 1 | documented | main.tf:181–184 |
| runner | Terraform | 1 | documented | argocd-integration.tf:31–102 |
| vault | Key Vault | 1 | documented | argocd-integration.tf:110–143 |
| management | Management cluster | 1 | documented | argocd-integration.tf:60–102; examples.d/declarative/README.md |

| ID | Source ID | Target ID | Label | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| vnet | network | aks | Subnet | documented | main.tf:1–12, 118–143 |
| logs-path | aks | logs | Logs | documented | main.tf:181–184 |
| grant | runner | aks | Grants AKS RBAC Cluster Admin | documented | argocd-integration.tf:31–47 |
| sync | management | aks | Syncs using workload identity | documented | argocd-integration.tf:78–101 |
| meta | runner | vault | Writes | documented | argocd-integration.tf:110–143 |
| eso | management | vault | Reads | documented | examples.d/declarative/workload/README.md |
| direct | runner | management | Automated path · Terraform writes the Secret directly | documented | argocd-integration.tf:60–102 |

## Assets

[Azure Architecture Icons](https://learn.microsoft.com/en-us/azure/architecture/icons/) V25, [CNCF artwork](https://github.com/cncf/artwork/tree/master/projects/argo) and [Simple Icons](https://simpleicons.org/).

## Unresolved

The deployment determines the actual network routes, DNS resolvers and identity assignments. The diagram does not establish live connectivity.
