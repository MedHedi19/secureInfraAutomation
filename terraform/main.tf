locals {
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
}

# Build the custom SSH-enabled Ubuntu target image locally
resource "docker_image" "ssh_target" {
  name         = "${var.project_name}/ssh-target:latest"
  keep_locally = true

  build {
    context    = "${path.module}/../docker/ssh-target"
    dockerfile = "Dockerfile"
    build_args = {
      AUTOMATION_USER = var.automation_user
    }
  }
}

# Isolated bridge network for internal application-to-database communication
resource "docker_network" "infra_net" {
  name       = "${var.project_name}-net"
  driver     = "bridge"
  attachable = false

  ipam_config {
    subnet  = var.network_subnet
    gateway = cidrhost(var.network_subnet, 1)
  }
}

# Persistent volumes for application content and PostgreSQL data
resource "docker_volume" "app_data" {
  name = "${var.project_name}-app-data"
}

resource "docker_volume" "db_data" {
  name = "${var.project_name}-db-data"
}

# Application Server (app01)
resource "docker_container" "app01" {
  name     = "app01"
  hostname = "app01"
  image    = docker_image.ssh_target.image_id
  restart  = "unless-stopped"

  env = [
    "AUTOMATION_USER=${var.automation_user}",
    "SSH_PUBLIC_KEY=${local.ssh_public_key}",
    "APP_ROLE=application",
    "DB_HOST=${var.db_ip}",
  ]

  # Bind SSH and HTTP strictly to localhost (127.0.0.1) rather than 0.0.0.0
  ports {
    internal = 22
    external = var.app_ssh_port
    ip       = "127.0.0.1"
  }

  ports {
    internal = 80
    external = var.app_http_port
    ip       = "127.0.0.1"
  }

  volumes {
    volume_name    = docker_volume.app_data.name
    container_path = "/var/www/app"
  }

  networks_advanced {
    name         = docker_network.infra_net.name
    ipv4_address = var.app_ip
  }

  depends_on = [
    docker_image.ssh_target,
    docker_network.infra_net,
    docker_volume.app_data,
  ]
}

# Database Server (db01) - No database ports published to host
resource "docker_container" "db01" {
  name     = "db01"
  hostname = "db01"
  image    = docker_image.ssh_target.image_id
  restart  = "unless-stopped"

  env = [
    "AUTOMATION_USER=${var.automation_user}",
    "SSH_PUBLIC_KEY=${local.ssh_public_key}",
    "APP_ROLE=database",
  ]

  # Only SSH is mapped to loopback for Ansible management; PostgreSQL 5432 stays internal
  ports {
    internal = 22
    external = var.db_ssh_port
    ip       = "127.0.0.1"
  }

  volumes {
    volume_name    = docker_volume.db_data.name
    container_path = "/var/lib/postgresql"
  }

  networks_advanced {
    name         = docker_network.infra_net.name
    ipv4_address = var.db_ip
  }

  depends_on = [
    docker_image.ssh_target,
    docker_network.infra_net,
    docker_volume.db_data,
  ]
}
