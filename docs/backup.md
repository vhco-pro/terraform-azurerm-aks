Setting up Azure Backup for AKS using Terraform involves a series of steps to ensure that your AKS cluster is ready for backup and that the backup extension is correctly configured. Here's a detailed walkthrough to guide you through the process:

### 1. Pre-Requisites

Before you start, make sure you have fulfilled the following pre-requisites:

- **Resource Provider Registration**: Register the `Microsoft.KubernetesConfiguration` resource provider at the subscription level. This can be done using Azure CLI with the command:
  ```bash
  az provider register --namespace Microsoft.KubernetesConfiguration

  # Monitor with
  az provider show -n Microsoft.KubernetesConfiguration
  ```

- **CSI Drivers and Snapshots**: Ensure that the Container Storage Interface (CSI) drivers and snapshots are enabled on your AKS cluster. If they are not, you need to enable these features. This might require recreating the cluster or modifying it with the necessary configurations.

Your AKS cluster has the necessary CSI drivers and snapshot controllers enabled, if this section is correct in your cluster yaml:

    ```json
    "storageProfile": {
        "diskCSIDriver": {
            "enabled": true
        },
        "fileCSIDriver": {
            "enabled": true
        },
        "snapshotController": {
            "enabled": true
        },
        "blobCSIDriver": {
            "enabled": true
        }
    }
    ```

- **AAD Pod Identity Exception**: If AAD pod identity is enabled on your AKS cluster, create a pod-identity exception specifically for the `dataprotection-microsoft` namespace. => outdated, we are using workload identity


Your cluster is using Workload Identity, if indicated in the `securityProfile` section:

```json
"securityProfile": {
    "workloadIdentity": {
        "enabled": true
    }
}
```

- **Storage Account and Blob Container**: The Backup Extension requires a storage account and a blob container as input. If your AKS cluster is inside a private virtual network, enable a Private Endpoint between the storage account and the AKS cluster.

add this config to the module via terraform

- **Network Configuration**: If your cluster is within a private virtual network and behind a firewall, make sure to apply the necessary FQDN/application rules as listed.

- **Region Support**: Verify that the region where your cluster is deployed is supported by Azure Backup for AKS by checking the Azure Backup support matrix.

### 2. Terraform Configuration

With the pre-requisites in place, you can proceed to modify your Terraform module for AKS to include the Azure Backup feature. Here's how you can do it:

#### Step 1: Define the Azure Storage Account and Blob Container

If not already configured, define a storage account and blob container in Terraform for storing the backups. Ensure the storage account is configured to allow access from your AKS cluster, especially if it's within a private network.

Yes, in Terraform, you can conditionally create resources based on a variable by utilizing the `count` parameter within your resource definition. This allows you to toggle the creation of certain resources on or off based on the value of a variable, essentially serving as a switch. When `count` is set to `0`, the resource will not be created; when set to `1` (or more), the resource(s) will be created.

Let’s say you have a variable named `enable_backup` in your module, which you want to use to control the creation of a storage account (or any other resource). You would define the variable in your variables file (`variables.tf` or within the module block) like this:

```hcl
variable "enable_backup" {
  description = "Flag to enable backup storage account creation"
  type        = bool
  default     = false
}
```

Then, in the resource definition for the storage account within your module, you would use the `count` attribute and set it based on the `enable_backup` variable:

```hcl
resource "azurerm_storage_account" "backup" {
  count               = var.enable_backup ? 1 : 0
  name                = "backupstorageacct${random_id.unique.hex}"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location
  account_tier        = "Standard"
  account_replication_type = "GRS"
  // Other necessary configurations...
}
```

In this example, the `azurerm_storage_account` resource will only be created if `enable_backup` is set to `true`. If `enable_backup` is `false`, `count` becomes `0`, and the resource will not be created.

### Usage

When you call the module from your Terraform workspace, you can then toggle the `enable_backup` variable as needed:

```hcl
module "aks_with_backup" {
  source = "./modules/aks-module"

  // other necessary variables...

  enable_backup = true // Set this to false to disable backup storage account creation
}
```

This approach provides a flexible way to conditionally create resources within your Terraform configurations, allowing for modular and customizable infrastructure as code.


#### Step 2: Integrate Azure Backup Extension

Use the `azurerm_kubernetes_cluster_extension` resource to add the Azure Backup extension to your AKS cluster. Here's an example configuration:

```hcl
resource "azurerm_kubernetes_cluster_extension" "backup_extension" {
  name                 = "BackupExtension"
  cluster_name         = azurerm_kubernetes_cluster.aks.name
  resource_group_name  = azurerm_kubernetes_cluster.aks.resource_group_name
  extension_type       = "Microsoft.ContainerService/BackupExtension"
  release_train        = "Stable"
  version              = "1.0"
  scope                = "namespace"
  target_namespace     = "dataprotection-microsoft"
  configuration_settings = {
    "backupEnabled"       = "true"
    "storageAccountName"  = "<your_storage_account_name>"
    "storageAccountKey"   = "<your_storage_account_key>"
    "backupPollingIntervalInMinutes" = "60"
  }
}
```

In this configuration:
- `cluster_name` and `resource_group_name` should be replaced with your AKS cluster's name and resource group name.
- `storageAccountName` and `storageAccountKey` should be replaced with your Azure Storage account details.

#### Step 3: Apply the Configuration

After setting up your Terraform configuration, apply the changes using Terraform commands (`terraform init`, `terraform plan`, and `terraform apply`). This will provision the Azure Backup extension on your AKS cluster.

### Conclusion

By following these steps, you can automate the setup of Azure Backup for your AKS clusters using Terraform. Ensure that all prerequisites are met and that your Terraform configurations are correctly set up to include the necessary resources and extensions for Azure Backup.
