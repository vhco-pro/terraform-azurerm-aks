# Workload Cluster - Declarative Onboarding Example

This example demonstrates **declarative onboarding** where cluster connection details are stored in Azure Key Vault and the ArgoCD cluster secret is managed externally.

## Overview

With declarative onboarding:
- `declarative_onboarding = true`
- `key_vault_config` is provided to specify where to store cluster secrets
- Module outputs cluster connection details (CA cert, API server URL) to Azure Key Vault
- ArgoCD cluster secret is NOT created by Terraform
- Secret is managed via External Secrets Operator or other GitOps tools

## Prerequisites

1. Azure subscription with appropriate permissions
2. **Deployed management cluster with ArgoCD** (see `../mgmt` example)
3. ArgoCD workload identity client ID from the management cluster
4. Existing virtual network and subnet for AKS
5. Existing Log Analytics workspace for monitoring
6. Azure AD group for cluster admins
7. **Azure Key Vault** for storing cluster connection details
8. **External Secrets Operator** (or similar) deployed in management cluster

## Configuration

Supply the variables declared in `variables.tf` through your workspace or local environment:

1. **Resource Group Module**: The public VH & Co module is pinned; set the resource group configuration as needed
2. **ArgoCD Workload Identity**: Supply both the managed identity object ID (`argocd_identity_principal_id`) and the application client ID (`argocd_identity_client_id`)
3. **Key Vault**. Supply the vault name, resource group and `registration_expiration_date` in RFC 3339 format. Update the registration before this date.
4. **Log Analytics Workspace**: Supply the Log Analytics workspace name and resource group variables
5. **Networking**: Supply the subnet, VNet, and resource group variables (use different service CIDR than mgmt cluster)
6. **Admin Groups**: Replace with your Azure AD group object IDs

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

## What the Module Does

The module:
1. Creates the AKS workload cluster
2. Grants ArgoCD workload identity RBAC permissions on the cluster
3. **Stores cluster connection details in Azure Key Vault**:
   - `${cluster_name}-ca-cert`: Base64-encoded cluster CA certificate
   - `${cluster_name}-server-url`: Kubernetes API server URL

## Post-Deployment: Create ArgoCD Cluster Secret

You need to create the ArgoCD cluster secret externally using one of these methods:

### Option 1: External Secrets Operator (Recommended)

Deploy an `ExternalSecret` resource that syncs from Key Vault to create the ArgoCD cluster secret:

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: cluster-dev-aks-app1-we-01
  namespace: argocd
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: azure-secret-store
    kind: SecretStore
  target:
    name: cluster-dev-aks-app1-we-01
    creationPolicy: Owner
    template:
      metadata:
        labels:
          argocd.argoproj.io/secret-type: cluster
      type: Opaque
      data:
        name: dev-aks-app1-we-01
        server: "{{ .serverUrl }}"
        config: |
          {
            "execProviderConfig": {
              "command": "argocd-k8s-auth",
              "args": ["azure"],
              "apiVersion": "client.authentication.k8s.io/v1beta1",
              "env": {
                "AAD_ENVIRONMENT_NAME": "AzurePublicCloud",
                "AZURE_CLIENT_ID": "<argocd-workload-identity-client-id>",
                "AZURE_TENANT_ID": "<your-tenant-id>",
                "AAD_LOGIN_METHOD": "workloadidentity"
              }
            },
            "tlsClientConfig": {
              "insecure": false,
              "caData": "{{ .caCert }}"
            }
          }
  data:
    - secretKey: caCert
      remoteRef:
        key: dev-aks-app1-we-01-ca-cert
    - secretKey: serverUrl
      remoteRef:
        key: dev-aks-app1-we-01-server-url
```

### Option 2: Manual Creation

Retrieve values from Key Vault and manually create the cluster secret in the ArgoCD namespace.

```bash
# Get values from Key Vault
CA_CERT=$(az keyvault secret show --vault-name argocd-prd-akv --name dev-aks-app1-we-01-ca-cert --query value -o tsv)
SERVER_URL=$(az keyvault secret show --vault-name argocd-prd-akv --name dev-aks-app1-we-01-server-url --query value -o tsv)

# Create cluster secret (use appropriate kubectl context for mgmt cluster)
kubectl create secret generic cluster-dev-aks-app1-we-01 \
  --from-literal=name=dev-aks-app1-we-01 \
  --from-literal=server="$SERVER_URL" \
  --from-literal=config='{"execProviderConfig":{"command":"argocd-k8s-auth","args":["azure"],"apiVersion":"client.authentication.k8s.io/v1beta1","env":{"AAD_ENVIRONMENT_NAME":"AzurePublicCloud","AZURE_CLIENT_ID":"<client-id>","AZURE_TENANT_ID":"<tenant-id>","AAD_LOGIN_METHOD":"workloadidentity"}},"tlsClientConfig":{"insecure":false,"caData":"'$CA_CERT'"}}' \
  -n argocd

# Add label
kubectl label secret cluster-dev-aks-app1-we-01 argocd.argoproj.io/secret-type=cluster -n argocd
```

## Benefits

1. **GitOps-aligned**: Cluster secrets managed as code via External Secrets Operator
2. **Separation of concerns**: Infrastructure (Terraform) separate from GitOps configuration
3. **External secret management**: Automatic sync from Key Vault
4. **Audit trail**: All changes tracked in Git
5. **Separate authentication**. Argo CD uses workload identity. Protect Terraform state because the cluster metadata and provider outputs can contain sensitive values.

## Resources Created

- AKS workload cluster with system node pool
- User-assigned managed identity for the cluster
- Network Contributor role assignments
- Azure RBAC role assignment for ArgoCD workload identity
- **Azure Key Vault secrets** (CA cert and API server URL)
- Azure Monitor integration

## Next Steps

1. Verify cluster secrets are created in the management cluster's ArgoCD namespace
2. Check ArgoCD UI to see the new cluster
3. Deploy applications to the new cluster using ArgoCD
