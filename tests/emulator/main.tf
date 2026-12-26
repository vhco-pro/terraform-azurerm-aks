variable "subscription_id" {
  type = string
}
variable "emulator_metadata_host" {
  type = string
}
variable "owner" {
  type    = string
  default = "example-team"
}
resource "azurerm_resource_group" "example" {
  name     = "example-aks-rg"
  location = "westeurope"
}
resource "azurerm_virtual_network" "example" {
  name                = "example-vnet"
  location            = azurerm_resource_group.example.location
  resource_group_name = azurerm_resource_group.example.name
  address_space       = ["10.10.0.0/16"]
}
resource "azurerm_subnet" "nodes" {
  name                 = "nodes"
  resource_group_name  = azurerm_resource_group.example.name
  virtual_network_name = azurerm_virtual_network.example.name
  address_prefixes     = ["10.10.1.0/24"]
}
resource "azurerm_log_analytics_workspace" "example" {
  name                = "example-aks-logs"
  location            = azurerm_resource_group.example.location
  resource_group_name = azurerm_resource_group.example.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}
resource "tls_private_key" "fixture" {
  algorithm = "RSA"
  rsa_bits  = 4096
}
module "cluster" {
  depends_on              = [azurerm_subnet.nodes]
  source                  = "../.."
  environment             = "development"
  project_name            = "example"
  cluster_version         = "1.34"
  is_mgmt_cluster         = true
  use_route_table         = false
  enable_private_cluster  = true
  enable_private_dns_zone = true
  resource_group = {
    id       = azurerm_resource_group.example.id
    name     = azurerm_resource_group.example.name
    location = azurerm_resource_group.example.location
    tags     = {}
  }
  networking = {
    subnet_name          = azurerm_subnet.nodes.name
    resource_group_name  = azurerm_resource_group.example.name
    virtual_network_name = azurerm_virtual_network.example.name
  }
  default_node_pool = {
    node_count   = 1
    max_pods     = 40
    os_disk_size = 60
    vm_size      = "Standard_D4s_v5"
  }
  linux_profile = {
    admin_username = "fixtureadmin"
    ssh_key        = tls_private_key.fixture.public_key_openssh
  }
  log_analytics_workspace_resource_id = azurerm_log_analytics_workspace.example.id
  custom_tags                         = { owner = var.owner }
}
