resource "azurerm_user_assigned_identity" "aks" {
  name                = "identity-${var.aks_cluster_name}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = var.tags
}

resource "azurerm_kubernetes_cluster" "main" {
  name                = var.aks_cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.aks_cluster_name
  kubernetes_version  = var.kubernetes_version

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  default_node_pool {
    name                = "systempool"
    node_count          = var.system_node_count
    vm_size             = var.node_vm_size
    type                = "VirtualMachineScaleSets"
    enable_auto_scaling = false
    vnet_subnet_id      = var.vnet_subnet_id
    os_disk_size_gb     = 30
    os_disk_type        = "Ephemeral"
    zones               = []

    node_labels = {
      "workload.type" = "system"
    }
  }

  network_profile {
    network_plugin    = "azure"
    network_policy    = "azure"
    load_balancer_sku = "standard"
    service_cidr      = "10.1.0.0/16"
    dns_service_ip    = "10.1.0.10"
  }

  role_based_access_control_enabled = true

  tags = var.tags
}

resource "azurerm_kubernetes_cluster_node_pool" "user" {
  name                  = "userpool"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  node_count            = var.user_node_count
  vm_size               = var.node_vm_size
  enable_auto_scaling   = var.enable_auto_scaling
  min_count             = var.enable_auto_scaling ? var.min_count : null
  max_count             = var.enable_auto_scaling ? var.max_count : null
  vnet_subnet_id        = var.vnet_subnet_id
  os_disk_size_gb       = 30
  os_disk_type          = "Ephemeral"
  zones                 = []

  node_labels = {
    "workload.type" = "user"
  }

  tags = var.tags
}
