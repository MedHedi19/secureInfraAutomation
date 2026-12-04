# Infrastructure Architecture

## Overview

This project implements a two-tier containerized infrastructure managed as code with **Terraform** and configured with **Ansible**:

- **Provisioning Layer (Terraform + Docker Provider):** Creates a custom Ubuntu 24.04 SSH-enabled image, an isolated Docker bridge network, persistent volumes, and two target containers (`app01` and `db01`).
- **Configuration Management Layer (Ansible over SSH):** Connects to both containers over loopback-bound SSH ports using Ed25519 key authentication and applies idempotent system baseline, SSH hardening, firewall boundary checks, PostgreSQL, and Nginx roles.

> **Architectural Scope:** Terraform uses `kreuzwerker/docker` to provision Linux containers rather than full virtual machines. This keeps local lab execution lightweight while preserving realistic SSH, user, service, and network-segmentation workflows.

## Topology Diagram

```mermaid
flowchart LR
    Host["WSL2 / Docker Host (127.0.0.1)"]
    Ansible["Ansible Control Node"]

    subgraph Net["Isolated Docker Bridge: secure-infra-net (172.28.10.0/24)"]
        App["app01 (172.28.10.10)\nUbuntu 24.04 + SSH + Nginx"]
        DB["db01 (172.28.10.20)\nUbuntu 24.04 + SSH + PostgreSQL"]
    end

    VolApp[("secure-infra-app-data\n/var/www/app")]
    VolDB[("secure-infra-db-data\n/var/lib/postgresql")]

    Host -->|"HTTP 127.0.0.1:8080 -> 80"| App
    Ansible -->|"SSH 127.0.0.1:2221 -> 22"| App
    Ansible -->|"SSH 127.0.0.1:2222 -> 22"| DB
    App -->|"PostgreSQL 5432/tcp (internal only)"| DB
    App --- VolApp
    DB --- VolDB
```

## Network & Port Allocation

| Component | Internal IP | Container Port | Host Binding | Purpose |
| --- | --- | --- | --- | --- |
| `secure-infra-net` | `172.28.10.0/24` | — | — | Isolated bridge network (`gateway: 172.28.10.1`) |
| `app01` | `172.28.10.10` | `22/tcp` | `127.0.0.1:2221` | Management SSH access (key-only) |
| `app01` | `172.28.10.10` | `80/tcp` | `127.0.0.1:8080` | Nginx HTTP application & `/health` endpoint |
| `db01` | `172.28.10.20` | `22/tcp` | `127.0.0.1:2222` | Management SSH access (key-only) |
| `db01` | `172.28.10.20` | `5432/tcp` | **Not published** | Internal-only PostgreSQL access from `app01` |

## Container Lifecycle Design

Standard Docker containers do not boot `systemd` as PID 1. If `sshd -D` ran directly as PID 1, restarting SSH via an Ansible handler (`service ssh restart`) would terminate PID 1 and stop the container.

To avoid lifecycle issues:
1. `docker/ssh-target/entrypoint.sh` generates host keys (`ssh-keygen -A`) if missing, injects the public key for the `devops` user with strict `0700`/`0600` permissions, validates `sshd -t`, and launches `/usr/sbin/sshd` in the background.
2. PID 1 runs a lightweight signal-trapping wait loop (`SIGTERM`/`SIGINT`), allowing `ssh`, `nginx`, `rsyslog`, and `postgresql` services to start and restart safely via SysV init scripts (`service <name> restart`).
