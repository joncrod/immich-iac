terraform {
  required_providers {
    portainer = {
      source = "portainer/portainer"
    }
    tailscale = {
      source = "tailscale/tailscale"
    }
  }
}
resource "portainer_stack" "immich" {
  name               = "immich"
  deployment_type    = "standalone"
  method             = "string"
  endpoint_id        = var.portainer_id
  stack_file_content = file("${path.module}/immich_docker-compose.yml")

  env {
    name  = "TS_AUTHKEY_PRIVATE"
    value = var.ts_immich_auth_key_private
  }
  env {
    name  = "TS_AUTHKEY_PUBLIC"
    value = var.ts_immich_auth_key_public
  }
  env {
    name = "TS_CONFIG"
    value = var.ts_config
  }
  env {
    name  = "IMMICH_VERSION"
    value = var.immich_version
  }
  env {
    name  = "UPLOAD_LOCATION"
    value = var.immich_uploads
  }
  env {
    name  = "IMMICH_DB"
    value = var.immich_db
  }
  env {
    name  = "DB_PASSWORD"
    value = var.immich_db_password
  }
  env {
    name  = "DB_USERNAME"
    value = "postgres"
  }
  env {
    name  = "DB_DATABASE_NAME"
    value = "immich"
  }
  env {
    name = "DB_DATA_LOCATION"
    value = var.immich_db
  }
}

data "tailscale_device" "freyja" {
  name = "freyja.opah-hake.ts.net"
}

resource "tailscale_device_subnet_routes" "home_route" {
  # Prefer the new, stable `node_id` attribute; the legacy `.id` field still works.
  device_id = data.tailscale_device.freyja.node_id
  routes = [
    "192.168.0.0/24",
  ]
}

resource "tailscale_device_tags" "device_tags" {
  # Prefer the new, stable `node_id` attribute; the legacy `.id` field still works.
  device_id = data.tailscale_device.freyja.node_id
  tags      = ["tag:host"]
}

resource "tailscale_dns_preferences" "preferences" {
  magic_dns = true
}

resource "tailscale_tailnet_settings" "settings" {
  acls_externally_managed_on                  = false
  devices_approval_on                         = false
  devices_auto_updates_on                     = true
  devices_key_duration_days                   = 90
  users_approval_on                           = true
  users_role_allowed_to_join_external_tailnet = "member"
  https_enabled                               = true
}
