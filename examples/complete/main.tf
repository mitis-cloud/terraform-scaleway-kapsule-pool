terraform {
  required_version = ">= 1.5.0"

  required_providers {
    scaleway = {
      source  = "scaleway/scaleway"
      version = ">= 2.81, < 3.0"
    }
  }
}

provider "scaleway" {
  region = "fr-par"
  zone   = "fr-par-1"
}

variable "cluster_id" {
  type        = string
  description = "Composite ID of an existing Kapsule cluster."
}

module "system_pool" {
  source = "../../"

  name       = "system"
  cluster_id = var.cluster_id
  node_type  = "BASIC2-A2C-8G"
  zone       = "fr-par-1"

  size                = 2
  autoscaling         = true
  min_size            = 2
  max_size            = 4
  wait_for_pool_ready = true

  public_ip_disabled = true
  root_volume_type   = "sbs_5k"

  labels = { env = "system" }

  tags = { environment = "example" }
}

module "dev_pool" {
  source = "../../"

  name       = "dev"
  cluster_id = var.cluster_id
  node_type  = "BASIC2-A4C-16G"
  zone       = "fr-par-2"

  size        = 0
  autoscaling = true
  min_size    = 0
  max_size    = 3

  public_ip_disabled = true
  root_volume_type   = "sbs_5k"

  labels = { env = "dev" }

  taints = [{
    key    = "env"
    value  = "dev"
    effect = "NoSchedule"
  }]

  tags = { environment = "example" }
}
