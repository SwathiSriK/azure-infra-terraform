variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-azure-aks"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "Production"
    Project     = "Azure-AKS"
    ManagedBy   = "Terraform"
  }
}

variable "storage_account_name" {
  description = "Name of the storage account for remote state (must be globally unique)"
  type        = string
  default     = "tfstateazureaks"
}

variable "vnet_name" {
  description = "Name of the virtual network"
  type        = string
  default     = "vnet-aks"
}

variable "vnet_address_space" {
  description = "Address space for the VNet"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "appgateway_public_ip_name" {
  description = "Name of the public IP for Application Gateway"
  type        = string
  default     = "pubip-appgateway"
}

variable "aks_cluster_name" {
  description = "Name of the AKS cluster"
  type        = string
  default     = "aks-cluster"
}

variable "kubernetes_version" {
  description = "Kubernetes version for AKS"
  type        = string
  default     = "1.33"
}

variable "aks_system_node_count" {
  description = "Number of system node pools"
  type        = number
  default     = 1
}

variable "aks_user_node_count" {
  description = "Initial number of user node pools"
  type        = number
  default     = 1
}

variable "aks_node_vm_size" {
  description = "VM size for AKS nodes"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "aks_enable_auto_scaling" {
  description = "Enable auto-scaling for AKS node pool"
  type        = bool
  default     = true
}

variable "aks_min_count" {
  description = "Minimum number of nodes in auto-scaling"
  type        = number
  default     = 1
}

variable "aks_max_count" {
  description = "Maximum number of nodes in auto-scaling"
  type        = number
  default     = 3
}
