data "azurerm_key_vault" "argocd" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group_name
}

resource "azurerm_role_assignment" "eso_key_vault_reader" {
  scope                = data.azurerm_key_vault.argocd.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = module.federated_credentials["argocd-prd-akv-access"].object_id
}

# The federated credentials module returns the principal ID. Look up the
# client IDs after it creates the identities for the service accounts.
data "azurerm_user_assigned_identity" "management" {
  for_each = module.federated_credentials

  name                = "${module.aks_mgmt.cluster_name}-${each.key}-umi"
  resource_group_name = module.resource_group.resource_group.name

  depends_on = [module.federated_credentials]
}

output "argocd_identity_principal_id" {
  description = "Principal ID for the workload cluster role assignment."
  value       = module.federated_credentials["argocd-prd"].object_id
}

output "argocd_identity_client_id" {
  description = "Client ID for the Argo CD service accounts and workload cluster configuration."
  value       = data.azurerm_user_assigned_identity.management["argocd-prd"].client_id
}

output "eso_identity_client_id" {
  description = "Client ID for the external-secrets service account on the management cluster."
  value       = data.azurerm_user_assigned_identity.management["argocd-prd-akv-access"].client_id
}
