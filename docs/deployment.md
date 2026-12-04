# Deployment Guide

This guide covers end-to-end setup from an Ubuntu WSL2 environment with Docker Engine/Docker Desktop.

## 1. Prerequisites

Inside WSL (`Ubuntu-24.04`):
- **Docker** (`docker info` succeeds)
- **Terraform** (`>= 1.5.0`)
- **Ansible** (`ansible-playbook`) + `community.postgresql` and `community.general` collections
- **OpenSSH client** (`ssh`, `ssh-keygen`)

If Terraform or Ansible are missing in WSL Ubuntu 24.04:

```bash
# Install Terraform (HashiCorp official APT repo)
sudo apt-get update && sudo apt-get install -y gnupg software-properties-common curl
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update && sudo apt-get install -y terraform

# Install Ansible and required collections
sudo apt-get install -y ansible
ansible-galaxy collection install -r ansible/requirements.yml
```

## 2. Generate SSH Key Pair

From the repository root:

```bash
mkdir -p keys
ssh-keygen -t ed25519 -f keys/id_ed25519 -N "" -C "secure-infra-automation"
chmod 700 keys
chmod 600 keys/id_ed25519
chmod 644 keys/id_ed25519.pub
```

## 3. Provision Infrastructure with Terraform

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply -auto-approve
```

Verify running containers and outputs:

```bash
terraform output
docker ps --filter "name=app01" --filter "name=db01"
```

## 4. Configure & Harden Servers with Ansible

From the `ansible/` directory:

```bash
cd ../ansible

# Verify SSH & Python connectivity
ansible all_servers -m ping

# Optional: dry-run check mode before applying changes
ansible-playbook playbooks/site.yml --check

# Apply full configuration (supplying a custom DB password)
APP_DB_PASSWORD="YourStrongLocalPassword!" ansible-playbook playbooks/site.yml
```

## 5. Verification

```bash
# 1. Verify Nginx application and health endpoint
curl -i http://127.0.0.1:8080/
curl -s http://127.0.0.1:8080/health

# 2. Verify root SSH login is rejected
ssh -p 2221 -i ../keys/id_ed25519 root@127.0.0.1

# 3. Verify PostgreSQL is NOT exposed on the host
nc -zv 127.0.0.1 5432

# 4. Verify app01 can reach db01 on PostgreSQL port 5432
ssh -p 2221 -i ../keys/id_ed25519 devops@127.0.0.1 "pg_isready -h 172.28.10.20 -p 5432"

# 5. Verify playbook idempotency (second run should show changed=0)
APP_DB_PASSWORD="YourStrongLocalPassword!" ansible-playbook playbooks/site.yml
```

## 6. Cleanup

```bash
cd ../terraform
terraform destroy -auto-approve
```
