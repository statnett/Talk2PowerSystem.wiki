Sample Mermaid diagram in GitHub wiki

```mermaid
flowchart LR
  Internet[Internet] -->|HTTPS| ALB["Azure Application Gateway (Layer 7 Load Balancer)"]
  ALB -->|Routes traffic| AKS["Azure Kubernetes Service (AKS)"]





  subgraph VNet["Azure Virtual Network"]
    SubnetALB["Subnet: ALB"] --> ALB
    SubnetAKS["Subnet: AKS"] --> AKS
    SubnetDB["Subnet: DB"] --> DB
  end
```