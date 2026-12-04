# Security Controls & Threat Boundary

## Defense-in-Depth Summary

This project applies security controls across four layers: container build, Terraform network/port exposure, Linux host/OS hardening via Ansible, and database access control.

### 1. SSH Hardening (`docker/ssh-target/sshd_config` & `roles/ssh_hardening`)

- **Root login disabled:** `PermitRootLogin no`
- **Password authentication disabled:** `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitEmptyPasswords no`
- **Key-only authentication:** `PubkeyAuthentication yes` using Ed25519 keys injected at container startup
- **User allowlist:** `AllowUsers devops` restricts SSH logins strictly to the dedicated automation account
- **Attack surface reduction:** `MaxAuthTries 3`, `LoginGraceTime 30`, `X11Forwarding no`, `AllowTcpForwarding no`, `AllowAgentForwarding no`, `PermitTunnel no`
- **Audit visibility:** `SyslogFacility AUTH` and `LogLevel VERBOSE`

### 2. Identity & Privilege Separation

- Dedicated non-root `devops` user created with a locked password (`passwd -l`).
- SSH key directories enforce strict permissions (`0700` for `~/.ssh`, `0600` for `authorized_keys`).
- Sudo configuration (`/etc/sudoers.d/90-devops`) is validated with `visudo -cf` before deployment.
- PostgreSQL creates a dedicated non-superuser role (`app_service` with `NOSUPERUSER, NOCREATEDB, NOCREATEROLE`) owning only the `company_app` database.

### 3. Firewall & Docker Host Boundary (`roles/firewall`)

> **Important Docker Networking Distinction:**
> In Docker bridge networking, published ports (`-p 127.0.0.1:8080:80`) are forwarded via host-level `iptables`/`nftables` NAT (`DOCKER` / `DOCKER-USER` chains). Installing UFW inside an unprivileged container **does not** protect Docker-published host ports, and unprivileged containers intentionally lack the `NET_ADMIN` capability needed to alter kernel netfilter tables.

Therefore, firewall enforcement is split cleanly:

1. **Docker Host Enforcement (Primary Network Perimeter):**
   - Management SSH ports (`2221`, `2222`) and HTTP (`8080`) are bound exclusively to `127.0.0.1` instead of `0.0.0.0`.
   - `db01` omits any port mapping for `5432/tcp`, preventing external/host-network exposure of PostgreSQL.
   - Internal communication happens privately on `secure-infra-net` (`172.28.10.0/24`).
   - On Linux hosts exposed to a LAN/WAN, additional ingress filtering belongs in the host's `DOCKER-USER` iptables chain.
2. **In-Container Enforcement (`roles/firewall`):**
   - Installs `ufw` and probes whether `NET_ADMIN` is present (`iptables -L -n`).
   - When `NET_ADMIN` is absent (least-privilege container default), it skips kernel rule mutation without failing and writes `/etc/security/firewall-boundary.txt` to document the boundary.
   - When `NET_ADMIN` is available (e.g., VM or privileged lab), it applies default-deny incoming rules allowing `22/tcp`, `80/tcp` on `app01`, and `5432/tcp` solely from `172.28.10.10` on `db01`.

### 4. Application & Database Hardening

- **Nginx (`roles/nginx`):** `server_tokens off`, security headers (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`), dotfile blocking (`location ~ /\.`), default site removed.
- **PostgreSQL (`roles/postgresql`):** `listen_addresses = '172.28.10.20,127.0.0.1'`; `pg_hba.conf` restricts remote connections strictly to `172.28.10.10/32` using `scram-sha-256`.
- **Secrets Management:** Private keys (`keys/`), `.tfvars`, and Terraform state files are excluded in `.gitignore`. Database password defaults to a local-dev fallback unless overridden via `APP_DB_PASSWORD`, `--extra-vars`, or Ansible Vault.
