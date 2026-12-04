# Terraform Infrastructure Layer

This directory provisions the local containerized infrastructure using the `kreuzwerker/docker` Terraform provider.

> **Architectural Note:** Terraform provisions **Ubuntu-based Docker containers** and an **isolated Docker bridge network** rather than full virtual machines. This provides lightweight, reproducible Linux targets for SSH-driven Ansible configuration.

## Files

| File | Purpose |
| --- | --- |
| `versions.tf` | Pins Terraform (`>= 1.5.0`) and `kreuzwerker/docker` (`~> 3.0.2`). |
| `providers.tf` | Configures the Docker provider socket endpoint. |
| `variables.tf` | Defines configurable network CIDRs, static IPs, ports, and SSH key paths. |
| `main.tf` | Builds the custom SSH target image and creates the network, volumes, `app01`, and `db01`. |
| `outputs.tf` | Exposes internal IPs, loopback SSH endpoints, and the application HTTP URL. |
| `terraform.tfvars.example` | Sample variable overrides (copy to `terraform.tfvars` if customizing). |

## Workflow Commands

```bash
# 1. Initialize providers and modules
terraform init

# 2. Format HCL files consistently
terraform fmt -check

# 3. Validate syntax and resource references
terraform validate

# 4. Preview changes before creating resources
terraform plan

# 5. Apply infrastructure changes
terraform apply

# 6. Tear down all provisioned containers, network, and volumes
terraform destroy
```
