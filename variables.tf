variable "portainer_url" {
  description = "The URL of your Portainer instance"
  type = string
  default = "https://127.0.0.1:9443"
}

variable "portainer_api_key" {
  description = "Portainer API key for authentication"
  type = string
  sensitive = true
}

variable "portainer_env" {
  description = "Portainer environment name"
  type = string
  default = "local"
}

variable "portainer_id" {
  description = "Portainer environment ID"
  type = number
  default = 3
}

variable "ts_immich_auth_key_private" {
  description = "Tailscale authentication key for Immich private access"
  type = string
  sensitive = true
}

variable "ts_immich_auth_key_public" {
  description = "Tailscale authentication key for Immich public access"
  type = string
  sensitive = true
}

variable "ts_api_key" {
  description = "Tailscale API key"
  type = string
  sensitive = true
}

variable "tailnet_id" {
  description = "Tailnet ID"
  type = string
}

variable "tailnet_admin_group" {
  description = "Tailscale Admin Group"
  type = string
  default = "autogroup:admin"
}

variable "immich_db_password" {
  description = "Immich postgres database password"
  type = string
  sensitive = true
}

variable "immich_db" {
  description = "Immich postgres database directory"
  type = string
  default = "/var/lib/immich/postgres"
}

variable "immich_uploads" {
  description = "Immich media directory"
  type = string
  default = "/mnt/media/immich/library"
}

variable "immich_version" {
  description = "Immich version number"
  type    = string
  default = "v3"
}

variable "ts_config" {
  description = "Tailscale configuration directory"
  type = string
  default = "/opt/ts/config"
}
