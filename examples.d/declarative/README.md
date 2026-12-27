# Declarative Onboarding

This directory contains examples for **declarative onboarding**, where cluster connection details are stored in Key Vault and ArgoCD cluster secrets are managed externally.

## Examples

- **[mgmt/](./mgmt/)** - Management cluster with separate identities for Argo CD and ESO
- **[workload/](./workload/)** - Workload cluster with declarative onboarding

## How It Works

With declarative onboarding (`declarative_onboarding = true`):

1. Deploy management cluster
2. Install ArgoCD and External Secrets Operator
3. Deploy workload cluster
4. **Terraform stores cluster connection details in Azure Key Vault**
5. Add the cluster overlay to Git. Argo CD syncs the ExternalSecret and ESO reads Key Vault to create the cluster Secret.
6. Cluster appears in ArgoCD

## When to Use

- Production environments
- GitOps-aligned workflows
- When you need separation between infrastructure and GitOps configuration
- When using External Secrets Operator or similar tools

## Prerequisites

- Existing Azure Key Vault using Azure RBAC
- External Secrets Operator (or similar) deployed in management cluster
