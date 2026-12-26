# Argo CD cluster Secret for AKS

The Secret belongs in the **management cluster**, in the namespace where Argo CD runs. Its `server` points to the **workload cluster**. The registration uses Entra Workload Identity to authenticate to that API.

## Choose who writes it

| Path | Writer | Source |
| --- | --- | --- |
| Automated | Terraform writes the Secret through the management Kubernetes provider. | [Workload example](../examples.d/automated/workload/) · [Secret resource](../argocd-integration.tf#L60-L102) |
| Declarative | Terraform writes the endpoint and CA to Key Vault. External Secrets Operator (ESO) reconciles the Secret in the management cluster. | [Workload example](../examples.d/declarative/workload/) · [Key Vault resources](../argocd-integration.tf#L113-L139) |

Use one writer per registration. The declarative example requires an RFC 3339 expiry for the two Key Vault entries. Refresh them before expiry and check that ESO has reconciled the new values.

## What goes into the Secret

The type is `Opaque` and the label `argocd.argoproj.io/secret-type` has the value `cluster`. The automated path names the Secret `cluster-<cluster-name>` in `argocd_namespace`, which defaults to `argocd`.

| Key | Value |
| --- | --- |
| `name` | Generated workload cluster name, for example `dev-aks-platform-we-01`. |
| `server` | Workload API URL from the AKS kubeconfig. |
| `config` | One JSON string containing the exec provider and TLS configuration. |

The Kubernetes provider accepts these string values and encodes them for the Kubernetes Secret API. In a manifest, use `stringData` for plain strings or base64-encode each complete value under `data`. The `config` value must be one string in either case.

The module builds `config` with `jsonencode`. Its `execProviderConfig` runs `argocd-k8s-auth azure` with `AAD_LOGIN_METHOD=workloadidentity`, the Azure tenant ID and an optional `AZURE_CLIENT_ID`. The TLS configuration sets `insecure` to false and uses the base64-encoded CA certificate from AKS as `caData`.

## Check the identities and network

1. Enable workload identity on the management cluster. Configure the federated credentials and Argo CD service accounts for the identities used by the server and application controller. The [declarative management example](../examples.d/declarative/mgmt/main.tf) shows the separate federation module.
2. Set `argocd_server_wi.principal_id` to the managed identity's **object ID**. The [role assignment](../argocd-integration.tf#L31-L47) grants AKS RBAC Cluster Admin on the workload cluster. Set `argocd_server_wi.client_id` to its **application client ID** when overriding the identity injected into the Argo CD pods.
3. Check connectivity from the management cluster to the workload API. For automated onboarding, the Terraform runner also needs access to the management API. For declarative onboarding, grant the ESO identity access to the two Key Vault entries.
4. Confirm the registration with `argocd cluster list`, then sync a test application and verify the resulting resource on the workload cluster. A registered Secret alone only confirms that the writer reached the management API.

Keep the Terraform state private. The provider can return sensitive kubeconfig fields even when Argo CD uses federated login.
