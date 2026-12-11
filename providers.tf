provider "portainer" {
  endpoint = var.portainer_url  
  api_key  = var.portainer_api_key
  skip_ssl_verify = true
}

provider "tailscale" {
  api_key = var.ts_api_key
  tailnet = var.tailnet_id
}
