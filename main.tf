terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "prodtfstate12"
    container_name       = "tfstate1"
    key                  = "terraform.tfstate"
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  tags = var.tags
}

module "vnet" {
  source = "./modules/vnet"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  vnet_name           = var.vnet_name
  address_space       = var.vnet_address_space
  tags                = var.tags

  depends_on = [azurerm_resource_group.main]
}

module "appgateway" {
  source = "./modules/appgateway"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  vnet_name           = module.vnet.vnet_name
  subnet_id           = module.vnet.appgateway_subnet_id
  public_ip_name      = var.appgateway_public_ip_name
  tags                = var.tags

  depends_on = [module.vnet]
}

module "aks" {
  source = "./modules/aks"

  resource_group_name  = azurerm_resource_group.main.name
  location             = azurerm_resource_group.main.location
  aks_cluster_name     = var.aks_cluster_name
  kubernetes_version   = var.kubernetes_version
  node_resource_group  = "${var.resource_group_name}-aks-nodes"
  vnet_subnet_id       = module.vnet.aks_subnet_id
  appgateway_subnet_id = module.vnet.appgateway_subnet_id
  system_node_count    = var.aks_system_node_count
  user_node_count      = var.aks_user_node_count
  node_vm_size         = var.aks_node_vm_size
  enable_auto_scaling  = var.aks_enable_auto_scaling
  min_count            = var.aks_min_count
  max_count            = var.aks_max_count
  tags                 = var.tags

  depends_on = [module.vnet, module.appgateway]
}

resource "azurerm_role_assignment" "aks_network_contributor" {
  scope                = module.vnet.vnet_id
  role_definition_name = "Network Contributor"
  principal_id         = module.aks.aks_identity_principal_id
}

resource "azurerm_role_assignment" "appgateway_contributor" {
  scope                = module.appgateway.appgateway_id
  role_definition_name = "Contributor"
  principal_id         = module.aks.aks_identity_principal_id
}
