# Azure AKS Infrastructure as Code

This Terraform project provisions a production-ready Azure Kubernetes Service (AKS) environment with Application Gateway, optimized for cost while maintaining essential production features.

## 📋 Table of Contents

- [Architecture Overview](#architecture-overview)
- [Infrastructure Components](#infrastructure-components)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Deployment](#deployment)
- [Post-Deployment](#post-deployment)
- [Cost Optimization](#cost-optimization)
- [Cleanup](#cleanup)

## 🏗️ Architecture Overview

```
Internet
   │
   ▼
Public IP (Static)
   │
   ▼
Application Gateway (Standard_v2)
   │
   ▼
Virtual Network (10.0.0.0/16)
   ├── Public Subnet (10.0.0.0/24) - Application Gateway
   └── Private Subnet (10.0.1.0/24) - AKS Nodes
           │
           ▼
      AKS Cluster
       ├── System Node Pool (1 node)
       └── User Node Pool (1-3 nodes, auto-scaling)
```

## 🧩 Infrastructure Components

### 1. Resource Group
- **Name**: `rg-azure-aks` (configurable)
- **Location**: `eastus` (configurable)
- Contains all infrastructure resources

### 2. Virtual Network (VNet)
- **Address Space**: `10.0.0.0/16`
- **Public Subnet**: `10.0.0.0/24` - For Application Gateway
- **Private Subnet**: `10.0.1.0/24` - For AKS nodes
- **Network Security Group**: Restricts traffic between subnets

### 3. Application Gateway
- **SKU**: Standard_v2 (pay-per-use, cost-optimized)
- **Capacity**: 1 (minimum, auto-scales)
- **SSL Policy**: AppGwSslPolicy20220101 (modern TLS 1.2/1.3)
- **Public IP**: Static Standard SKU
- **Listeners**: HTTP (port 80), HTTPS (port 443)
- **Backend Pool**: Configured for AKS services

### 4. Azure Kubernetes Service (AKS)
- **Kubernetes Version**: 1.33 (non-LTS, no Premium tier required)
- **Networking**: Azure CNI
- **Network Policy**: Azure Network Policy enabled
- **Load Balancer**: Standard SKU
- **Service CIDR**: 10.1.0.0/16
- **DNS Service IP**: 10.1.0.10

#### Node Pools

**System Node Pool:**
- **Purpose**: Critical system components (kube-system pods)
- **Node Count**: 1 (fixed)
- **VM Size**: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- **OS Disk**: Ephemeral, 30GB
- **Labels**: `workload.type = "system"`

**User Node Pool:**
- **Purpose**: Application workloads
- **Node Count**: 1-3 (auto-scaling enabled)
- **VM Size**: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- **OS Disk**: Ephemeral, 30GB
- **Labels**: `workload.type = "user"`

### 5. Security & RBAC
- **Managed Identity**: User-assigned identity for AKS (no secrets)
- **RBAC**: Kubernetes RBAC enabled
- **Role Assignments**:
  - Network Contributor on VNet (for AKS)
  - Contributor on Application Gateway (for AKS integration)
- **Network Security Groups**: Control traffic between subnets

### 6. Remote State Backend
- **Storage Account**: `prodtfstate12` (external, not managed by Terraform)
- **Resource Group**: `rg-tfstate`
- **Container**: `tfstate1`
- **State File**: `terraform.tfstate`

## 📦 Prerequisites

### Required Tools
1. **Azure CLI** (v2.50.0+)
   ```powershell
   az --version
   ```

2. **Terraform** (v1.0+)
   ```powershell
   terraform --version
   ```

3. **kubectl** (for AKS management)
   ```powershell
   az aks install-cli
   kubectl version --client
   ```

### Azure Requirements
- Active Azure subscription (Pay-as-you-go)
- Contributor or Owner role on subscription
- Access to remote state storage account (`prodtfstate12`)

### Azure Login
```powershell
az login
az account list --output table
az account set --subscription "<your-subscription-id>"
```

## 🚀 Quick Start

### 1. Configure Variables
```powershell
# Copy example file
Copy-Item terraform.tfvars.example terraform.tfvars

# Edit with your values
notepad terraform.tfvars
```

### 2. Initialize Terraform
```powershell
terraform init
```

### 3. Plan Deployment
```powershell
terraform plan -out=tfplan
```

### 4. Deploy Infrastructure
```powershell
terraform apply tfplan
```

**Deployment Time**: ~15-20 minutes

### 5. Connect to AKS
```powershell
$RG = terraform output -raw resource_group_name
$AKS = terraform output -raw aks_cluster_name
az aks get-credentials --resource-group $RG --name $AKS
kubectl get nodes
```

## ⚙️ Configuration

### Key Variables (terraform.tfvars)

```hcl
# Resource Group
resource_group_name = "rg-azure-aks"
location            = "eastus"

# Virtual Network
vnet_name         = "vnet-aks"
vnet_address_space = ["10.0.0.0/16"]

# Application Gateway
appgateway_public_ip_name = "pubip-appgateway"

# AKS Configuration
aks_cluster_name   = "aks-cluster"
kubernetes_version = "1.33"  # Non-LTS version

# Node Configuration
aks_system_node_count = 1
aks_user_node_count   = 1
aks_node_vm_size      = "Standard_D2s_v3"  # 2 vCPU, 8GB RAM

# Auto-scaling
aks_enable_auto_scaling = true
aks_min_count           = 1
aks_max_count           = 3

# Tags
tags = {
  Environment = "Production"
  Project     = "Azure-AKS"
  ManagedBy   = "Terraform"
}
```

### Remote State Backend

The remote state backend is pre-configured in `main.tf`:
- **Storage Account**: `prodtfstate12`
- **Resource Group**: `rg-tfstate`
- **Container**: `tfstate1`

No additional configuration needed.

## 📊 Deployment

### Step-by-Step Deployment

1. **Review Configuration**
   ```powershell
   terraform validate
   terraform plan
   ```

2. **Deploy Infrastructure**
   ```powershell
   terraform apply
   # Type 'yes' when prompted
   ```

3. **Verify Deployment**
   ```powershell
   # List resources
   az resource list --resource-group rg-azure-aks --output table

   # Get AKS credentials
   az aks get-credentials --resource-group rg-azure-aks --name aks-cluster

   # Check nodes
   kubectl get nodes
   kubectl get pods --all-namespaces
   ```

4. **Get Application Gateway IP**
   ```powershell
   terraform output appgateway_public_ip
   ```

## 🔧 Post-Deployment

### Connect to AKS Cluster

```powershell
# Get credentials
az aks get-credentials --resource-group rg-azure-aks --name aks-cluster

# Verify connection
kubectl get nodes
kubectl cluster-info
```

### Deploy Sample Application

```powershell
# Create namespace
kubectl create namespace sample-app

# Deploy nginx
kubectl create deployment nginx --image=nginx -n sample-app

# Expose as LoadBalancer service
kubectl expose deployment nginx --port=80 --type=LoadBalancer -n sample-app

# Get service IP
kubectl get svc -n sample-app
```

### Configure Application Gateway Backend

After deploying your AKS services, update the Application Gateway backend pool to point to your AKS service IPs. This can be done via:
- Azure Portal: Application Gateway → Backend pools
- Azure CLI: Update backend pool configuration
- Terraform: Modify the Application Gateway module

## 💰 Cost Optimization

### Estimated Monthly Costs (East US)

| Resource | Configuration | Estimated Cost |
|----------|--------------|----------------|
| AKS Control Plane | Free tier | $0 |
| AKS Nodes | 1-3 × Standard_D2s_v3 | $75-150/month |
| Application Gateway | Standard_v2, capacity 1 | ~$200/month + data processing |
| Public IP | Static Standard | ~$3/month |
| VNet | Free | $0 |
| **Total** | | **~$278-353/month** |

### Cost Optimization Features

1. **Small VM Sizes**: Standard_D2s_v3 (2 vCPU, 8GB) - minimal viable size
2. **Auto-scaling**: Scales down to 1 node during low usage
3. **Ephemeral OS Disks**: No storage costs for OS disks
4. **Single Zone**: Avoids cross-zone data transfer costs
5. **Non-LTS Kubernetes**: No Premium tier requirement
6. **Standard_v2 App Gateway**: Pay-per-use model

### Additional Cost Savings

- **Development/Testing**: Use smaller VM sizes or spot instances
- **Scheduled Scaling**: Scale down during off-hours
- **Reserved Instances**: 1-3 year commitments for 30-60% savings
- **Resource Cleanup**: Delete resources when not in use

## 🧹 Cleanup

To destroy all resources and avoid ongoing costs:

```powershell
# Review what will be destroyed
terraform plan -destroy

# Destroy all resources
terraform destroy
# Type 'yes' when prompted
```

**Note**: This will delete all resources. The remote state file will remain in the storage account.

## 📁 Project Structure

```
Task2/
├── main.tf                    # Main Terraform configuration
├── variables.tf               # Variable definitions
├── outputs.tf                 # Output values
├── terraform.tfvars.example   # Example configuration
├── README.md                  # This file
├── ARCHITECTURE.md            # Detailed architecture diagrams
├── DEPLOYMENT.md              # Detailed deployment guide
└── modules/
    ├── vnet/                  # Virtual network module
    ├── appgateway/            # Application Gateway module
    └── aks/                   # AKS cluster module
```

## 🔍 Useful Commands

```powershell
# Terraform
terraform init                 # Initialize backend and providers
terraform plan                 # Preview changes
terraform apply                # Apply changes
terraform destroy              # Destroy all resources
terraform output               # View outputs
terraform state list           # List resources in state

# Azure CLI
az aks get-credentials --resource-group rg-azure-aks --name aks-cluster
az resource list --resource-group rg-azure-aks --output table

# Kubernetes
kubectl get nodes
kubectl get pods --all-namespaces
kubectl get svc --all-namespaces
```

## 📝 Notes

- **Remote State**: State is stored in `prodtfstate12/tfstate1/terraform.tfstate`
- **State Locking**: Automatic state locking prevents concurrent modifications
- **Team Collaboration**: Multiple users can share the same remote backend
- **Kubernetes Version**: Using non-LTS version (1.33) to avoid Premium tier requirement
- **VM Size**: Standard_D2s_v3 is used for cost optimization and broad availability

## 🆘 Troubleshooting

### Common Issues

1. **VM Size Not Available**
   - **Solution**: Update `aks_node_vm_size` in `terraform.tfvars` to an available size
   - **Check**: `az vm list-sizes --location eastus`

2. **Insufficient Quotas**
   - **Solution**: Check Azure subscription quotas and request increases
   - **Portal**: Subscriptions → Usage + quotas

3. **AKS Cluster Creation Fails**
   - **Solution**: Verify subnet has enough IP addresses (minimum /24)
   - **Check**: Ensure service CIDR (10.1.0.0/16) doesn't conflict

4. **Application Gateway Backend Unhealthy**
   - **Solution**: Ensure AKS service is running and NSG allows traffic
   - **Check**: Application Gateway → Backend health in Azure Portal

5. **State Lock Error**
   - **Solution**: Check for running Terraform processes or stale locks
   - **Fix**: `terraform force-unlock <lock-id>` (if needed)

## 📚 Additional Resources

- [Terraform Azure Provider Documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [AKS Documentation](https://docs.microsoft.com/azure/aks/)
- [Application Gateway Documentation](https://docs.microsoft.com/azure/application-gateway/)
- [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)

---

**Created for**: Azure Infrastructure as Code Project  
**Status**: Production-Ready, Cost-Optimized
