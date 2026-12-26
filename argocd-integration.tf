# ArgoCD Integration for AKS
# This module handles both management cluster (where ArgoCD runs) and target cluster configurations

// if mgmt true -> create federated credential for ArgoCD server
// if mgmt false -> create cluster secret in mgmt cluster, assign roles to argocd server wi


data "azurerm_client_config" "current" {}

# Data source for Key Vault (declarative onboarding only)
data "azurerm_key_vault" "argocd" {
  count               = !var.is_mgmt_cluster && var.declarative_onboarding && var.key_vault_config != null ? 1 : 0
  name                = var.key_vault_config.name
  resource_group_name = var.key_vault_config.resource_group_name
}

# =============================================================================
# MANAGEMENT CLUSTER RESOURCES (only created when is_mgmt_cluster = true)
# =============================================================================

# For management clusters, we assume ArgoCD workload identity is already configured
# and configured by the owning workspace.

# =============================================================================
# TARGET CLUSTER RESOURCES (only created when is_mgmt_cluster = false)
# =============================================================================
# These resources are created for both automatic and declarative onboarding modes
# as they configure the necessary Azure RBAC permissions for ArgoCD access

# Grant the ArgoCD workload identity cluster admin permissions on the target cluster
resource "azurerm_role_assignment" "argocd_server_role_assignment" {
  count                = var.is_mgmt_cluster ? 0 : 1
  principal_id         = var.argocd_server_wi.principal_id
  scope                = azurerm_kubernetes_cluster.cluster.id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"

  lifecycle {
    precondition {
      condition     = var.argocd_server_wi.enabled && var.argocd_server_wi.principal_id != null
      error_message = "Provide the Argo CD managed identity principal ID for workload cluster onboarding."
    }
  }

  depends_on = [
    azurerm_kubernetes_cluster.cluster
  ]
}

# =============================================================================
# CLUSTER SECRET (for target clusters - automatic onboarding only)
# =============================================================================
# Note: This creates the ArgoCD cluster secret in the MANAGEMENT cluster
# The Kubernetes provider must be configured to point to the management cluster
# when this resource is created, not the target cluster being defined.
#
# For declarative onboarding (declarative_onboarding = true), this resource is NOT created.
# Instead, outputs are stored in Azure Key Vault and the cluster secret is created
# externally using tools like External Secrets Operator or manual kubectl apply.

resource "kubernetes_secret_v1" "argocd_cluster" {
  count = !var.is_mgmt_cluster && !var.declarative_onboarding ? 1 : 0

  depends_on = [
    azurerm_role_assignment.argocd_server_role_assignment,
    azurerm_kubernetes_cluster.cluster
  ]

  metadata {
    name      = "cluster-${local.cluster_name}"
    namespace = var.argocd_namespace
    labels = {
      "argocd.argoproj.io/secret-type" = "cluster"
    }
  }

  type = "Opaque"

  data = {
    name   = local.cluster_name
    server = azurerm_kubernetes_cluster.cluster.kube_config[0].host
    config = jsonencode({
      # Use argocd-k8s-auth with Azure workload identity for authentication
      execProviderConfig = {
        command    = "argocd-k8s-auth"
        args       = ["azure"]
        apiVersion = "client.authentication.k8s.io/v1beta1"
        env = merge({
          AAD_ENVIRONMENT_NAME = "AzurePublicCloud"
          AZURE_TENANT_ID      = data.azurerm_client_config.current.tenant_id
          # These will be automatically injected by the workload identity mutating admission webhook
          # AZURE_FEDERATED_TOKEN_FILE = "/var/run/secrets/azure/tokens/azure-identity-token"
          # AZURE_AUTHORITY_HOST = "https://login.microsoftonline.com/"
          AAD_LOGIN_METHOD = "workloadidentity"
        }, var.argocd_server_wi.client_id == null ? {} : { AZURE_CLIENT_ID = var.argocd_server_wi.client_id })
      }
      tlsClientConfig = {
        insecure = false
        caData   = azurerm_kubernetes_cluster.cluster.kube_config[0].cluster_ca_certificate
      }
    })
  }
}

# =============================================================================
# KEY VAULT SECRETS (for target clusters - declarative onboarding only)
# =============================================================================
# These secrets are created in the specified Key Vault when declarative_onboarding is true
# They will be consumed by External Secrets Operator or similar tools to create ArgoCD cluster secrets

# Public CA metadata has no credential lifetime. Trivy cannot evaluate the
# caller's optional expiry at scan time. Review by 2027-03-31.
#trivy:ignore:AZU-0017:exp:2027-03-31
resource "azurerm_key_vault_secret" "cluster_ca_cert" {
  count           = !var.is_mgmt_cluster && var.declarative_onboarding && var.key_vault_config != null ? 1 : 0
  name            = "${local.cluster_name}-ca-cert"
  content_type    = "text/plain"
  expiration_date = var.key_vault_config.expiration_date
  value           = azurerm_kubernetes_cluster.cluster.kube_config[0].cluster_ca_certificate
  key_vault_id    = data.azurerm_key_vault.argocd[0].id

  depends_on = [
    azurerm_kubernetes_cluster.cluster
  ]
}

# The endpoint is connection metadata. See the CA expiry policy above.
#trivy:ignore:AZU-0017:exp:2027-03-31
resource "azurerm_key_vault_secret" "cluster_api_server_url" {
  count           = !var.is_mgmt_cluster && var.declarative_onboarding && var.key_vault_config != null ? 1 : 0
  name            = "${local.cluster_name}-server-url"
  content_type    = "text/plain"
  expiration_date = var.key_vault_config.expiration_date
  value           = azurerm_kubernetes_cluster.cluster.kube_config[0].host
  key_vault_id    = data.azurerm_key_vault.argocd[0].id

  depends_on = [
    azurerm_kubernetes_cluster.cluster
  ]
}
