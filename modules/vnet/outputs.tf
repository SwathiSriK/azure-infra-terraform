output "vnet_id" {
  description = "ID of the virtual network"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.main.name
}

output "appgateway_subnet_id" {
  description = "ID of the Application Gateway subnet"
  value       = azurerm_subnet.appgateway.id
}

output "aks_subnet_id" {
  description = "ID of the AKS subnet"
  value       = azurerm_subnet.aks.id
}

output "appgateway_subnet_address_prefix" {
  description = "Address prefix of the Application Gateway subnet"
  value       = azurerm_subnet.appgateway.address_prefixes[0]
}

output "aks_subnet_address_prefix" {
  description = "Address prefix of the AKS subnet"
  value       = azurerm_subnet.aks.address_prefixes[0]
}
