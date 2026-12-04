output "network_name" {
  description = "Name of the isolated Docker bridge network."
  value       = docker_network.infra_net.name
}

output "network_subnet" {
  description = "CIDR subnet assigned to the isolated Docker network."
  value       = var.network_subnet
}

output "app01_internal_ip" {
  description = "Internal IP address of app01 inside the Docker network."
  value       = var.app_ip
}

output "db01_internal_ip" {
  description = "Internal IP address of db01 inside the Docker network."
  value       = var.db_ip
}

output "app01_ssh_endpoint" {
  description = "Localhost SSH endpoint for app01."
  value       = "127.0.0.1:${var.app_ssh_port}"
}

output "db01_ssh_endpoint" {
  description = "Localhost SSH endpoint for db01."
  value       = "127.0.0.1:${var.db_ssh_port}"
}

output "app01_http_url" {
  description = "Localhost HTTP URL served by Nginx on app01."
  value       = "http://127.0.0.1:${var.app_http_port}"
}
