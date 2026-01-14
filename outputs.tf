output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_location" {
  description = "Location of the resource group"
  value       = azurerm_resource_group.main.location
}

output "vnet_id" {
  description = "ID of the virtual network"
  value       = module.vnet.vnet_id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = module.vnet.vnet_name
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster"
  value       = module.aks.aks_cluster_name
}

output "aks_fqdn" {
  description = "FQDN of the AKS cluster"
  value       = module.aks.aks_fqdn
}

output "aks_kube_config" {
  description = "Kubernetes config to connect to the cluster"
  value       = module.aks.kube_config
  sensitive   = true
}

output "appgateway_public_ip" {
  description = "Public IP address of the Application Gateway"
  value       = module.appgateway.public_ip_address
}

output "appgateway_id" {
  description = "ID of the Application Gateway"
  value       = module.appgateway.appgateway_id
}

output "storage_account_name" {
  description = "Name of the storage account for remote state"
  value       = "prodtfstate12"
}

output "kubectl_connect_command" {
  description = "Command to connect to AKS cluster"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.main.name} --name ${module.aks.aks_cluster_name}"
}
