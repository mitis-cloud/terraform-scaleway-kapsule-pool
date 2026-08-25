locals {
  enabled = var.create

  tags = [for k, v in var.tags : "${k}=${v}"]

  min_size = var.autoscaling ? coalesce(var.min_size, var.size) : null
  max_size = var.autoscaling ? coalesce(var.max_size, var.size) : null
}

resource "scaleway_k8s_pool" "this" {
  count = local.enabled ? 1 : 0

  name       = var.name
  cluster_id = var.cluster_id
  node_type  = var.node_type
  region     = var.region
  zone       = var.zone
  version    = var.kubernetes_version

  size        = var.size
  autoscaling = var.autoscaling
  min_size    = local.min_size
  max_size    = local.max_size
  autohealing = var.autohealing

  public_ip_disabled     = var.public_ip_disabled
  root_volume_type       = var.root_volume_type
  root_volume_size_in_gb = var.root_volume_size_in_gb
  container_runtime      = var.container_runtime
  placement_group_id     = var.placement_group_id
  security_group_id      = var.security_group_id
  wait_for_pool_ready    = var.wait_for_pool_ready

  labels       = var.labels
  kubelet_args = var.kubelet_args
  tags         = local.tags

  dynamic "taints" {
    for_each = var.taints
    content {
      key    = taints.value.key
      value  = taints.value.value
      effect = taints.value.effect
    }
  }

  dynamic "startup_taints" {
    for_each = var.startup_taints
    content {
      key    = startup_taints.value.key
      value  = startup_taints.value.value
      effect = startup_taints.value.effect
    }
  }

  dynamic "upgrade_policy" {
    for_each = length([for v in values(var.upgrade_policy) : v if v != null]) > 0 ? [var.upgrade_policy] : []
    content {
      max_surge       = upgrade_policy.value.max_surge
      max_unavailable = upgrade_policy.value.max_unavailable
    }
  }

  lifecycle {
    precondition {
      condition     = !var.autoscaling || coalesce(var.min_size, var.size) <= coalesce(var.max_size, var.size)
      error_message = "min_size must not exceed max_size."
    }

    precondition {
      condition     = !var.wait_for_pool_ready || !var.autoscaling || coalesce(var.min_size, var.size) > 0
      error_message = "wait_for_pool_ready cannot be used with min_size = 0: the pool may legitimately have no nodes and the apply would block until it times out."
    }
  }
}
