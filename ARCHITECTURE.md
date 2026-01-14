# Architecture Diagram

## High-Level Architecture

```mermaid
graph TB
    Internet[Internet Users]
    PublicIP[Public IP<br/>Static Standard]
    AppGW[Application Gateway<br/>Standard_v2<br/>Load Balancer]
    
    subgraph VNet["Virtual Network (10.0.0.0/16)"]
        direction TB
        PublicSubnet[Public Subnet<br/>10.0.0.0/24<br/>Application Gateway]
        PrivateSubnet[Private Subnet<br/>10.0.1.0/24<br/>AKS Nodes]
        
        subgraph AKS["AKS Cluster"]
            direction TB
            SystemPool[System Node Pool<br/>System Workloads<br/>Taints: CriticalAddonsOnly]
            UserPool[User Node Pool<br/>Application Workloads<br/>Auto-scaling: 1-3 nodes]
            Pods[Application Pods<br/>Services]
        end
        
        NSG[Network Security Group<br/>Traffic Rules]
    end
    
    Storage[Storage Account<br/>Terraform State<br/>LRS]
    Identity[Managed Identity<br/>RBAC]
    
    Internet -->|HTTPS/HTTP| PublicIP
    PublicIP --> AppGW
    AppGW -->|Routes Traffic| PublicSubnet
    PublicSubnet -->|Backend Pool| PrivateSubnet
    PrivateSubnet --> AKS
    AKS --> SystemPool
    AKS --> UserPool
    UserPool --> Pods
    NSG -.->|Secures| PrivateSubnet
    Identity -.->|Authenticates| AKS
    Storage -.->|Stores State| Terraform
    
    style Internet fill:#e1f5ff
    style PublicIP fill:#fff4e6
    style AppGW fill:#ffe6e6
    style VNet fill:#e6f3ff
    style AKS fill:#e6ffe6
    style Storage fill:#f0e6ff
    style Identity fill:#ffe6f0
```

## Network Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         Internet (0.0.0.0/0)                        │
└──────────────────────────────────┬──────────────────────────────────┘
                                   │
                                   │ HTTPS (443) / HTTP (80)
                                   ▼
                    ┌──────────────────────────────┐
                    │   Public IP (Static)         │
                    │   IP: <assigned-ip>          │
                    └──────────────┬───────────────┘
                                   │
                                   ▼
        ┌──────────────────────────────────────────────────┐
        │     Application Gateway (Standard_v2)            │
        │     ┌────────────────────────────────────────┐  │
        │     │ Frontend: HTTP Listener (Port 80)      │  │
        │     │ Frontend: HTTPS Listener (Port 443)    │  │
        │     └────────────────────────────────────────┘  │
        │     ┌────────────────────────────────────────┐  │
        │     │ Backend Pool: AKS Services             │  │
        │     │ Backend Settings: HTTP, Port 80        │  │
        │     └────────────────────────────────────────┘  │
        │     ┌────────────────────────────────────────┐  │
        │     │ Routing Rule: Basic                    │  │
        │     └────────────────────────────────────────┘  │
        └──────────────┬───────────────────────────────────┘
                       │
                       │ Backend Health Probe
                       │ Traffic: 10.0.0.0/24 → 10.0.1.0/24
                       ▼
┌──────────────────────────────────────────────────────────────────────┐
│                    Virtual Network (10.0.0.0/16)                     │
│                                                                      │
│  ┌────────────────────────────┐  ┌──────────────────────────────┐  │
│  │  Public Subnet             │  │  Private Subnet              │  │
│  │  10.0.0.0/24               │  │  10.0.1.0/24                 │  │
│  │                            │  │                              │  │
│  │  Application Gateway       │  │  ┌────────────────────────┐  │  │
│  │  - Frontend IP: 10.0.0.x   │  │  │ AKS Nodes              │  │  │
│  │  - Backend Pool Config     │  │  │ - System Pool (1 node) │  │  │
│  │                            │  │  │ - User Pool (1-3 nodes)│  │  │
│  │                            │  │  └──────────┬─────────────┘  │  │
│  │                            │  │             │                │  │
│  │                            │  │  ┌──────────▼─────────────┐  │  │
│  │                            │  │  │ Pod Network            │  │  │
│  │                            │  │  │ Service CIDR:          │  │  │
│  │                            │  │  │ 10.1.0.0/16            │  │  │
│  │                            │  │  │ DNS: 10.1.0.10          │  │  │
│  │                            │  │  └────────────────────────┘  │  │
│  │                            │  │                              │  │
│  │                            │  │  Network Security Group      │  │
│  │                            │  │  - Allow: 10.0.0.0/24 →     │  │
│  │                            │  │    80, 443, 8080            │  │
│  │                            │  │  - Allow: Outbound Internet  │  │
│  └────────────────────────────┘  └──────────────────────────────┘  │
│                                                                      │
└──────────────────────────────────────────────────────────────────────┘
```

## Component Details

### 1. Application Gateway Layer
- **Type**: Standard_v2 (pay-per-use)
- **Capacity**: 1 (minimum, auto-scales)
- **Public IP**: Static Standard SKU
- **Listeners**: HTTP (80), HTTPS (443)
- **Backend**: AKS services in private subnet
- **Health Probes**: Automatic backend health monitoring

### 2. Virtual Network
- **Address Space**: 10.0.0.0/16
- **Public Subnet**: 10.0.0.0/24 (Application Gateway)
- **Private Subnet**: 10.0.1.0/24 (AKS nodes)
- **Service CIDR**: 10.1.0.0/16 (Kubernetes services)
- **DNS**: 10.1.0.10

### 3. AKS Cluster
- **Networking**: Azure CNI
- **Network Policy**: Azure Network Policy
- **Load Balancer**: Standard SKU
- **System Node Pool**:
  - VM Size: Standard_B2s (2 vCPU, 4GB RAM)
  - Count: 1
  - OS Disk: Ephemeral, 30GB
  - Purpose: System components (kube-system)
- **User Node Pool**:
  - VM Size: Standard_B2s (2 vCPU, 4GB RAM)
  - Count: 1-3 (auto-scaling)
  - OS Disk: Ephemeral, 30GB
  - Purpose: Application workloads

### 4. Security Layers
- **Network Security Group**: Controls traffic between subnets
- **Managed Identity**: User-assigned identity for AKS
- **RBAC**: Kubernetes RBAC enabled
- **Role Assignments**: Least privilege access

### 5. State Management
- **Storage Account**: LRS replication
- **Container**: Private access
- **Encryption**: TLS 1.2 minimum

## Traffic Flow

1. **Inbound Request**:
   ```
   Internet → Public IP → Application Gateway → AKS Service → Pod
   ```

2. **Outbound Request** (Pod to Internet):
   ```
   Pod → AKS Node → NAT Gateway (if configured) → Internet
   ```

3. **Internal Communication**:
   ```
   Pod → Kubernetes Service (ClusterIP) → Pod
   ```

## High Availability Design

### Current Configuration (Cost-Optimized)
- Single zone deployment
- Auto-scaling enabled (1-3 nodes)
- Application Gateway Standard_v2 (zone-redundant capable)

### Production-Ready Enhancement Options
- **Multi-Zone**: Deploy across 3 availability zones
- **Zone-Enabled VMs**: Use zone-enabled VM sizes
- **Application Gateway Zones**: Enable zone redundancy
- **AKS Availability Zones**: Configure node pools across zones

## Scalability

- **Horizontal Scaling**: Auto-scaling node pool (1-3 nodes)
- **Application Gateway**: Auto-scales based on traffic
- **Pod Scaling**: Kubernetes HPA (Horizontal Pod Autoscaler)
- **Vertical Scaling**: Upgrade VM sizes as needed

## Cost Breakdown

| Component | Configuration | Monthly Cost (Est.) |
|-----------|--------------|---------------------|
| AKS Control Plane | Free | $0 |
| AKS Nodes | 1-3 × B2s | $75-150 |
| Application Gateway | Standard_v2, capacity 1 | $200+ |
| Public IP | Static Standard | $3 |
| VNet | Free | $0 |
| Storage Account | LRS, minimal | $0.02 |
| **Total** | | **~$278-353** |

## Security Posture

- ✅ Private subnet for AKS (no direct internet)
- ✅ Network Security Groups
- ✅ Network Policies enabled
- ✅ Managed Identity (no secrets)
- ✅ RBAC enabled
- ✅ TLS 1.2 minimum
- ⚠️ WAF disabled (can be enabled)
- ⚠️ Private AKS cluster (can be enabled)
- ⚠️ Azure AD integration (optional)
