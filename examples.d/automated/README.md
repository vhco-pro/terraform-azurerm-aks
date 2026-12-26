# Automated Onboarding

This directory contains examples for **automated onboarding**, where Terraform automatically creates the ArgoCD cluster secret.

## Examples

- **[mgmt/](./mgmt/)** - Management cluster that hosts ArgoCD
- **[workload/](./workload/)** - Workload cluster with automatic registration

## How It Works

With automated onboarding (`declarative_onboarding = false` - default):

1. Deploy management cluster
2. Install ArgoCD
3. Deploy workload cluster
4. **Terraform automatically creates the cluster secret in the management cluster's ArgoCD namespace**
5. Cluster immediately appears in ArgoCD

## When to Use

- Quick setup and testing
- Development environments
- When you want immediate cluster discovery
- Simple deployment workflows
