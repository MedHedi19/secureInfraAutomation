variable "docker_host" {
  description = "Docker daemon socket or TCP endpoint."
  type        = string
  default     = "unix:///var/run/docker.sock"
}

variable "project_name" {
  description = "Prefix used for naming Docker networks, volumes, and containers."
  type        = string
  default     = "secure-infra"
}

variable "automation_user" {
  description = "Non-root SSH automation username created in the target image."
  type        = string
  default     = "devops"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key file injected into target containers for Ansible access."
  type        = string
  default     = "../keys/id_ed25519.pub"
}

variable "network_subnet" {
  description = "CIDR subnet for the isolated Docker bridge network."
  type        = string
  default     = "172.28.10.0/24"
}

variable "app_ip" {
  description = "Static internal IPv4 address for app01 on the isolated Docker network."
  type        = string
  default     = "172.28.10.10"
}

variable "db_ip" {
  description = "Static internal IPv4 address for db01 on the isolated Docker network."
  type        = string
  default     = "172.28.10.20"
}

variable "app_ssh_port" {
  description = "Loopback host port mapped to app01 SSH (port 22)."
  type        = number
  default     = 2221
}

variable "db_ssh_port" {
  description = "Loopback host port mapped to db01 SSH (port 22)."
  type        = number
  default     = 2222
}

variable "app_http_port" {
  description = "Loopback host port mapped to app01 Nginx HTTP (port 80)."
  type        = number
  default     = 8080
}
