variable "create" {
  type        = bool
  description = "Whether to create any resources."
  default     = true
}

variable "name" {
  type        = string
  description = <<-EOT
    Pool name.

    Node hostnames are composed as `scw-<cluster>-<pool>-<hash>` and then truncated,
    so a long pool name that repeats the cluster name produces unreadable hostnames.
    Keep this a bare noun such as `system` or `prod`.
  EOT
}

variable "cluster_id" {
  type        = string
  description = "Composite ID of the parent Kapsule cluster."
}

variable "node_type" {
  type        = string
  description = <<-EOT
    Instance type backing the pool.

    Scaleway has no spot or preemptible market, so the instance family is the main
    cost lever: BASIC2 (Ampere arm64) runs roughly 53% cheaper than POP2 at equal
    vCPU and RAM, and is not interruptible. BASIC2 and BASIC3 are offered only in
    fr-par-1, fr-par-2, nl-ams-1 and nl-ams-2 — pl-waw has neither.

    arm64 families require multi-architecture images.
  EOT
}

variable "size" {
  type        = number
  description = "Node count. With autoscaling enabled this is the initial size only; `min_size` and `max_size` govern thereafter."
  default     = 1
}

variable "autoscaling" {
  type        = bool
  description = "Let the cluster autoscaler resize this pool."
  default     = false
}

variable "min_size" {
  type        = number
  description = "Autoscaler floor. Zero is supported and is how non-production pools cost nothing outside working hours."
  default     = null
}

variable "max_size" {
  type        = number
  description = "Autoscaler ceiling. Defaults to `size` when null."
  default     = null
}

variable "autohealing" {
  type        = bool
  description = "Replace nodes that fail their health checks."
  default     = true
}

variable "region" {
  type        = string
  description = "Scaleway region. Defaults to the provider's region when null."
  default     = null
}

variable "zone" {
  type        = string
  description = "Availability zone for this pool's nodes. Pools are zonal; create one pool per zone to spread a cluster across an entire region."
  default     = null
}

variable "kubernetes_version" {
  type        = string
  description = "Pin the pool to a specific Kubernetes version. Defaults to the cluster's version when null."
  default     = null
}

variable "public_ip_disabled" {
  type        = bool
  description = <<-EOT
    Give nodes private addresses only.

    Requires a Public Gateway on the cluster's private network advertising the
    default route, otherwise nodes cannot pull images or reach any external service.

    Also relieves the Organization-wide quota of 50 Instance IPs, which Kapsule's
    default isolation mode consumes one node at a time.
  EOT
  default     = false
}

variable "root_volume_type" {
  type        = string
  description = "Root volume type: `l_ssd` (local), `b_ssd` (legacy block), `sbs_5k` or `sbs_15k` (block storage)."
  default     = null

  validation {
    condition     = var.root_volume_type == null ? true : contains(["l_ssd", "b_ssd", "sbs_5k", "sbs_15k"], var.root_volume_type)
    error_message = "root_volume_type must be one of: l_ssd, b_ssd, sbs_5k, sbs_15k."
  }
}

variable "root_volume_size_in_gb" {
  type        = number
  description = "Root volume size in GB. Scaleway's default applies when null."
  default     = null
}

variable "container_runtime" {
  type        = string
  description = "Container runtime. containerd is the only runtime any supported Kubernetes version offers; the others remain in the API enum for historical reasons."
  default     = "containerd"
}

variable "placement_group_id" {
  type        = string
  description = "Placement group for the pool's nodes, capped by Scaleway at 20 instances."
  default     = null
}

variable "security_group_id" {
  type        = string
  description = "Security group applied to the pool's nodes."
  default     = null
}

variable "labels" {
  type        = map(string)
  description = "Kubernetes node labels, for nodeSelector and affinity targeting."
  default     = {}
}

variable "taints" {
  type = list(object({
    key    = string
    value  = string
    effect = string
  }))
  description = <<-EOT
    Node taints reserving the pool for particular workloads.

    Leave at least one pool untainted. Not all of Scaleway's own control-plane addons
    are DaemonSets, so tainting every pool in a cluster leaves nothing schedulable for
    them and the cluster degrades quietly.
  EOT
  default     = []

  validation {
    condition     = alltrue([for t in var.taints : contains(["NoSchedule", "PreferNoSchedule", "NoExecute"], t.effect)])
    error_message = "Each taint effect must be NoSchedule, PreferNoSchedule or NoExecute."
  }
}

variable "startup_taints" {
  type = list(object({
    key    = string
    value  = string
    effect = string
  }))
  description = "Taints applied while a node starts up and removed once it is ready, for holding pods back until a DaemonSet has initialised the node."
  default     = []
}

variable "kubelet_args" {
  type        = map(string)
  description = "Extra kubelet arguments. Marked experimental by Scaleway."
  default     = {}
}

variable "upgrade_policy" {
  type = object({
    max_surge       = optional(number)
    max_unavailable = optional(number)
  })
  description = <<-EOT
    Rolling upgrade behaviour for the pool.

    Leave both null to inherit Scaleway's defaults. `max_unavailable` must be at
    least 1 when set: the API rejects 0 with `upgrade_policy.max_unavailable does
    not respect constraint, value must be between 1 and 20`, which is easy to trip
    when reaching for "never take a node out of service".
  EOT
  default     = {}

  validation {
    condition     = var.upgrade_policy.max_unavailable == null ? true : var.upgrade_policy.max_unavailable >= 1 && var.upgrade_policy.max_unavailable <= 20
    error_message = "upgrade_policy.max_unavailable must be between 1 and 20 when set. Leave it null to inherit Scaleway's default."
  }

  validation {
    condition     = var.upgrade_policy.max_surge == null ? true : var.upgrade_policy.max_surge >= 0 && var.upgrade_policy.max_surge <= 20
    error_message = "upgrade_policy.max_surge must be between 0 and 20 when set."
  }
}

variable "wait_for_pool_ready" {
  type        = bool
  description = "Block until every node reports ready. Leave false for pools with `min_size = 0`, which may legitimately have no nodes at all."
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the pool. Rendered as `key=value` strings, since Scaleway tags are a list rather than a map."
  default     = {}
}
