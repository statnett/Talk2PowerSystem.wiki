Sample Mermaid diagram in GitHub wiki

```mermaid
---
Title: Architecture
--- 

flowchart LR
  Internet[Internet] -->|HTTPS| ALB["Azure Application Gateway (Layer 7 Load Balancer)"]
  ALB -->|Routes traffic| AKS["Azure Kubernetes Service (AKS)"]





  subgraph VNet["Azure Virtual Network"]
    SubnetALB["Subnet: ALB"] --> ALB((ALB))
    SubnetAKS["Subnet: AKS"] --> AKS
    SubnetDB["Subnet: DB"] --> DB[(GraphDB)]
  end
```