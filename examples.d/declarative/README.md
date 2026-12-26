# Declarative Onboarding

This directory contains examples for **declarative onboarding**, where cluster connection details are stored in Key Vault and ArgoCD cluster secrets are managed externally.

## Examples

- **[mgmt/](./mgmt/)** - Management cluster that hosts ArgoCD (same as automated)
- **[workload/](./workload/)** - Workload cluster with declarative onboarding

## How It Works

With declarative onboarding (`declarative_onboarding = true`):

1. Deploy management cluster
2. Install ArgoCD and External Secrets Operator
3. Deploy workload cluster
4. **Terraform stores cluster connection details in Azure Key Vault**
5. External Secrets Operator syncs from Key Vault to create ArgoCD cluster secret
6. Cluster appears in ArgoCD

## When to Use

- Production environments
- GitOps-aligned workflows
- When you need separation between infrastructure and GitOps configuration
- When using External Secrets Operator or similar tools

## Prerequisites

- Azure Key Vault
- External Secrets Operator (or similar) deployed in management cluster
