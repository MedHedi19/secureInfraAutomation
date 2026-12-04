# Secure Infrastructure Automation

A reproducible, container-backed Infrastructure as Code (IaC) and Configuration Management project using **Terraform**, **Docker**, and **Ansible** to provision, configure, and harden a two-tier web and database environment.

---

## 1. Project Overview

**Secure Infrastructure Automation** demonstrates how to provision isolated server environments with Terraform and configure them over SSH with Ansible using security-hardened defaults. Rather than using paid cloud VMs, the project provisions lightweight **Ubuntu 24.04 Docker containers** on an isolated Docker bridge network as SSH-managed Linux targets.

## 2. Objectives

- Provision reproducible infrastructure (containers, network, volumes) using **Terraform**.
- Build a hardened, key-authenticated **OpenSSH Ubuntu target image**.
- Configure application (`app01`) and database (`db01`) tiers using modular **Ansible roles**.
- Enforce **SSH hardening**, **least-privilege user/sudo access**, **network isolation**, and **service-level access restrictions**.
- Document the real security boundary between **Docker host networking** and **in-container controls**.

## 3. Technologies Used

- **Terraform** (`>= 1.5.0`, `kreuzwerker/docker ~> 3.0.2`) — Local infrastructure provisioning
- **Docker** — Containerized Ubuntu 24.04 servers and isolated bridge networking
- **Ansible** — Idempotent configuration management and security hardening over SSH
- **OpenSSH** — Key-only management access with hardened daemon configuration
- **Nginx** — Hardened HTTP web server on `app01`
- **PostgreSQL** — Internal-only relational database on `db01`
- **WSL2 (Ubuntu 24.04)** — Local Linux control environment on Windows 11

## 4. Architecture Diagram

```mermaid
flowchart LR
    User["Developer / Browser"]
    Control["WSL2 Ansible Control Node"]

    subgraph Bridge["Docker Isolated Bridge: secure-infra-net (172.28.10.0/24)"]
        App["app01 (172.28.10.10)\nUbuntu 24.04 | SSH | Nginx"]
        DB["db01 (172.28.10.20)\nUbuntu 24.04 | SSH | PostgreSQL"]
    end

    AppVol[("secure-infra-app-data")]
    DBVol[("secure-infra-db-data")]

    User -->|"HTTP 127.0.0.1:8080 -> 80"| App
    Control -->|"SSH (Ed25519) 127.0.0.1:2221 -> 22"| App
    Control -->|"SSH (Ed25519) 127.0.0.1:2222 -> 22"| DB
    App -->|"PostgreSQL 5432/tcp (Internal Only)"| DB
    App --- AppVol
    DB --- DBVol
```

## 5. Infrastructure Description

| Node | Role | Internal IP | Exposed Host Ports | Services |
| --- | --- | --- | --- | --- |
| `app01` | Application Server | `172.28.10.10` | `127.0.0.1:2221 -> 22`, `127.0.0.1:8080 -> 80` | `sshd`, `rsyslog`, `nginx` |
| `db01` | Database Server | `172.28.10.20` | `127.0.0.1:2222 -> 22` (DB port **not** exposed) | `sshd`, `rsyslog`, `postgresql` |

Additional details are documented in [docs/architecture.md](docs/architecture.md).

## 6. Repository Structure

```text
.
├── .gitignore
├── README.md
├── ansible/
│   ├── ansible.cfg
│   ├── requirements.yml
│   ├── inventory/
│   │   ├── hosts.ini
│   │   └── group_vars/
│   │       └── all.yml
│   ├── playbooks/
│   │   ├── site.yml
│   │   ├── common.yml
│   │   ├── ssh-hardening.yml
│   │   ├── firewall.yml
│   │   ├── application.yml
│   │   └── database.yml
│   └── roles/
│       ├── common/
│       ├── ssh_hardening/
│       ├── firewall/
│       ├── nginx/
│       └── postgresql/
├── docker/
│   └── ssh-target/
│       ├── Dockerfile
│       ├── entrypoint.sh
│       └── sshd_config
├── docs/
│   ├── architecture.md
│   ├── deployment.md
│   └── security.md
└── terraform/
    ├── README.md
    ├── main.tf
    ├── outputs.tf
    ├── providers.tf
    ├── terraform.tfvars.example
    ├── variables.tf
    └── versions.tf
```

## 7. Prerequisites

Run from **WSL2 (Ubuntu 24.04)** with Docker socket access (`/var/run/docker.sock`):

- Docker Engine or Docker Desktop with WSL2 integration
- Terraform `>= 1.5.0`
- Ansible (`ansible-playbook`) + collections in `ansible/requirements.yml`
- OpenSSH (`ssh`, `ssh-keygen`)

## 8. Installation Instructions

1. Clone the repository inside your WSL workspace or navigate to the project directory.
2. Install Ansible Galaxy dependencies:
   ```bash
   ansible-galaxy collection install -r ansible/requirements.yml
   ```
3. Generate an Ed25519 SSH key pair (excluded from Git via `.gitignore`):
   ```bash
   mkdir -p keys
   ssh-keygen -t ed25519 -f keys/id_ed25519 -N "" -C "secure-infra-automation"
   chmod 700 keys && chmod 600 keys/id_ed25519 && chmod 644 keys/id_ed25519.pub
   ```

## 9. Deployment Instructions

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

See [terraform/README.md](terraform/README.md) and [docs/deployment.md](docs/deployment.md) for full details.

## 10. Ansible Execution Instructions

```bash
cd ansible

# Test SSH connectivity and Python interpreter discovery
ansible all_servers -m ping

# Run full configuration and hardening
APP_DB_PASSWORD="YourStrongLocalPassword!" ansible-playbook playbooks/site.yml
```

Individual playbooks can also be run independently:
- `playbooks/common.yml` — System packages, timezone, permissions, `rsyslog`
- `playbooks/ssh-hardening.yml` — Hardened `sshd_config`, key permissions, validated sudoers
- `playbooks/firewall.yml` — Container-aware UFW policy & host boundary documentation
- `playbooks/database.yml` — PostgreSQL installation, internal bind, `scram-sha-256`, DB & user setup
- `playbooks/application.yml` — Nginx installation, security headers, sample app & `/health`

## 11. Security Measures

- **SSH Hardening:** `PermitRootLogin no`, `PasswordAuthentication no`, `AllowUsers devops`, `MaxAuthTries 3`, `X11Forwarding no`.
- **Network Isolation:** Loopback-only host bindings (`127.0.0.1`), PostgreSQL port `5432` omitted from host port mappings, and `pg_hba.conf` locked to `172.28.10.10/32` with `scram-sha-256`.
- **Docker vs Container Firewall Awareness:** Explains and enforces host-level isolation rather than misrepresenting in-container UFW as protection for Docker NAT ports.
- **No Committed Secrets:** Private keys, `.tfvars`, and `.tfstate` are ignored in `.gitignore`.

Read the full security model in [docs/security.md](docs/security.md).

## 12. Testing and Validation

```bash
# Container status
docker ps --filter "name=app01" --filter "name=db01"

# Ansible connectivity
cd ansible && ansible all_servers -m ping

# Nginx response & health check
curl -s http://127.0.0.1:8080/health

# Verify root SSH login is denied
ssh -p 2221 -i keys/id_ed25519 root@127.0.0.1

# Verify PostgreSQL is unreachable from the host, but reachable from app01
nc -zv 127.0.0.1 5432
ssh -p 2221 -i keys/id_ed25519 devops@127.0.0.1 "pg_isready -h 172.28.10.20 -p 5432"
```

## 13. Troubleshooting

- **`Permission denied (publickey)` when running Ansible:** Confirm `keys/id_ed25519.pub` existed before `terraform apply` and `keys/id_ed25519` has `0600` permissions.
- **Docker permission denied in WSL:** Ensure your WSL user is in the `docker` group (`sudo usermod -aG docker $USER`) and restart WSL.
- **Missing `community.postgresql` module:** Run `ansible-galaxy collection install -r ansible/requirements.yml`.

## 14. Cleanup Instructions

```bash
cd terraform
terraform destroy
```

## 15. Future Improvements

- Add **Ansible Vault** encryption for `group_vars` secrets and TLS certificates.
- Add **HTTPS/TLS termination** in Nginx using self-signed or local CA certificates.
- Add **Fail2ban / centralized log shipping** (e.g., Loki/Promtail) for SSH and Nginx audit logs.
- Add a **CI pipeline** (GitHub Actions) running `terraform fmt`, `terraform validate`, `ansible-lint`, and `tflint`.
