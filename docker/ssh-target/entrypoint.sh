#!/usr/bin/env bash
set -euo pipefail

AUTOMATION_USER="${AUTOMATION_USER:-devops}"
SSH_DIR="/home/${AUTOMATION_USER}/.ssh"
AUTH_KEYS="${SSH_DIR}/authorized_keys"

mkdir -p /run/sshd
mkdir -p "${SSH_DIR}"

# Generate host keys if not already present (supports persistent host key volumes if mounted)
ssh-keygen -A

# Inject authorized public key from environment variable or mounted key file
if [[ -n "${SSH_PUBLIC_KEY:-}" ]]; then
    printf '%s\n' "${SSH_PUBLIC_KEY}" > "${AUTH_KEYS}"
elif [[ -f /etc/ssh-keys/authorized_keys ]]; then
    cp /etc/ssh-keys/authorized_keys "${AUTH_KEYS}"
fi

if [[ -f "${AUTH_KEYS}" ]]; then
    chmod 0600 "${AUTH_KEYS}"
fi
chmod 0700 "${SSH_DIR}"
chown -R "${AUTOMATION_USER}:${AUTOMATION_USER}" "${SSH_DIR}"

# Validate sshd configuration before starting
/usr/sbin/sshd -t

# Start rsyslog if installed (best effort inside container)
if command -v rsyslogd >/dev/null 2>&1; then
    rsyslogd || true
fi

# Start sshd as a background service so Ansible handlers can safely restart ssh
# without terminating PID 1 and crashing the container.
/usr/sbin/sshd

# Handle container stop signals cleanly
trap 'kill -TERM $(cat /run/sshd.pid 2>/dev/null || true) 2>/dev/null || true; exit 0' SIGTERM SIGINT

while true; do
    sleep 60 &
    wait $!
done
