FROM ubuntu:24.04

ARG AUTOMATION_USER=devops
ARG DEBIAN_FRONTEND=noninteractive

# Install OpenSSH server, Python3 (required by Ansible), sudo, and baseline network/admin tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server \
    sudo \
    python3 \
    python3-apt \
    ca-certificates \
    curl \
    iproute2 \
    iputils-ping \
    netcat-openbsd \
    rsyslog \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Prepare sshd runtime directory and generate host keys cleanly at startup if missing
RUN mkdir -p /run/sshd && chmod 0755 /run/sshd

# Create dedicated non-root automation user with locked password (key-only SSH)
RUN useradd -m -s /bin/bash -U "${AUTOMATION_USER}" \
    && passwd -l "${AUTOMATION_USER}" \
    && mkdir -p "/home/${AUTOMATION_USER}/.ssh" \
    && chmod 0700 "/home/${AUTOMATION_USER}/.ssh" \
    && chown -R "${AUTOMATION_USER}:${AUTOMATION_USER}" "/home/${AUTOMATION_USER}/.ssh"

# Configure scoped sudo for Ansible privilege escalation (become)
RUN echo "${AUTOMATION_USER} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/90-${AUTOMATION_USER}" \
    && chmod 0440 "/etc/sudoers.d/90-${AUTOMATION_USER}"

# Apply hardened baseline SSH daemon configuration
COPY sshd_config /etc/ssh/sshd_config
RUN sed -i 's/\r$//' /etc/ssh/sshd_config && chmod 0644 /etc/ssh/sshd_config

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod 0755 /usr/local/bin/entrypoint.sh

ENV AUTOMATION_USER=${AUTOMATION_USER}

EXPOSE 22

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
