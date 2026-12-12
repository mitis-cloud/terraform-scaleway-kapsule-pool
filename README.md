<a href="https://mitis.dev/en/open-source/#terraform">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/banner-dark.png">
    <img src="docs/assets/banner-light.png" width="100%" alt="mitis — Kapsule node pool.">
  </picture>
</a>

# terraform-scaleway-kapsule-pool

Creates a node pool for a Scaleway Kubernetes Kapsule cluster.

Deliberately separate from the cluster module: pools are zonal, are the unit you scale,
taint and replace, and a cluster usually has several with different lifecycles. Calling
this module once per pool keeps each one's state and blast radius its own.

## Usage

```hcl
module "system_pool" {
  source  = "mitis-cloud/kapsule-pool/scaleway"
  version = "~> 1.0"

  name       = "system"
  cluster_id = module.cluster.id
  node_type  = "BASIC2-A2C-8G"
  zone       = "fr-par-1"

  size                = 2
  autoscaling         = true
  min_size            = 2
  max_size            = 4
  wait_for_pool_ready = true

  public_ip_disabled = true
}
```

## Cost, without a spot market

**Scaleway has no spot or preemptible instances** — not for Kapsule, not anywhere. If
you are porting a design that leaned on spot for non-production, the shape of the plan
has to change, not just the numbers. Three levers replace it:

1. **Instance family.** BASIC2 (Ampere arm64) is roughly 53% cheaper than POP2 at equal
   vCPU and RAM, which is comparable to typical spot discounts — and it is not
   interruptible, so there is no eviction handling to write. It needs multi-architecture
   images. BASIC2 and BASIC3 exist only in fr-par-1, fr-par-2, nl-ams-1 and nl-ams-2;
   pl-waw has neither, so the "cheap region" is in fact the expensive one.
2. **`min_size = 0`.** Kapsule supports pools that scale to zero. Combined with a
   scheduled downscaler this makes non-production pools cost nothing overnight.
3. **`expander = "price"`** on the cluster autoscaler, so scale-up picks the cheapest
   node group that fits.

## Other behaviour worth knowing

**Leave one pool untainted.** Not all of Scaleway's control-plane addons are DaemonSets.
Taint every pool in a cluster and there is nothing for them to land on; the cluster
degrades quietly rather than failing loudly.

**`public_ip_disabled` needs a Public Gateway** on the cluster's private network,
advertising the default route. Without one, nodes cannot pull images. In exchange you
stop consuming the Organization's 50-Instance-IP quota one node at a time, and you get a
single stable egress address.

**Keep `name` short.** Node hostnames are built as `scw-<cluster>-<pool>-<hash>` and then
truncated. A pool name that repeats the cluster name produces hostnames like
`scw-acme-prod-plat-acme-prod-platfo-2e3f13`.

**`wait_for_pool_ready` and `min_size = 0` are incompatible** — the apply would block
until it times out waiting for nodes that should not exist. The module rejects the
combination at plan time.

## Examples

- [complete](examples/complete) — an always-on system pool and a tainted scale-to-zero pool.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.5.0 |
| scaleway | >= 2.81, < 3.0 |

## Providers

| Name | Version |
|------|---------|
| scaleway | >= 2.81, < 3.0 |

## Resources

| Name | Type |
|------|------|
| [scaleway_k8s_pool.this](https://registry.terraform.io/providers/scaleway/scaleway/latest/docs/resources/k8s_pool) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| cluster\_id | Composite ID of the parent Kapsule cluster. | `string` | n/a | yes |
| name | Pool name.<br/><br/>Node hostnames are composed as `scw-<cluster>-<pool>-<hash>` and then truncated,<br/>so a long pool name that repeats the cluster name produces unreadable hostnames.<br/>Keep this a bare noun such as `system` or `prod`. | `string` | n/a | yes |
| node\_type | Instance type backing the pool.<br/><br/>Scaleway has no spot or preemptible market, so the instance family is the main<br/>cost lever: BASIC2 (Ampere arm64) runs roughly 53% cheaper than POP2 at equal<br/>vCPU and RAM, and is not interruptible. BASIC2 and BASIC3 are offered only in<br/>fr-par-1, fr-par-2, nl-ams-1 and nl-ams-2 — pl-waw has neither.<br/><br/>arm64 families require multi-architecture images. | `string` | n/a | yes |
| autohealing | Replace nodes that fail their health checks. | `bool` | `true` | no |
| autoscaling | Let the cluster autoscaler resize this pool. | `bool` | `false` | no |
| container\_runtime | Container runtime. containerd is the only runtime any supported Kubernetes version offers; the others remain in the API enum for historical reasons. | `string` | `"containerd"` | no |
| create | Whether to create any resources. | `bool` | `true` | no |
| kubelet\_args | Extra kubelet arguments. Marked experimental by Scaleway. | `map(string)` | `{}` | no |
| kubernetes\_version | Pin the pool to a specific Kubernetes version. Defaults to the cluster's version when null. | `string` | `null` | no |
| labels | Kubernetes node labels, for nodeSelector and affinity targeting. | `map(string)` | `{}` | no |
| max\_size | Autoscaler ceiling. Defaults to `size` when null. | `number` | `null` | no |
| min\_size | Autoscaler floor. Zero is supported and is how non-production pools cost nothing outside working hours. | `number` | `null` | no |
| placement\_group\_id | Placement group for the pool's nodes, capped by Scaleway at 20 instances. | `string` | `null` | no |
| public\_ip\_disabled | Give nodes private addresses only.<br/><br/>Requires a Public Gateway on the cluster's private network advertising the<br/>default route, otherwise nodes cannot pull images or reach any external service.<br/><br/>Also relieves the Organization-wide quota of 50 Instance IPs, which Kapsule's<br/>default isolation mode consumes one node at a time. | `bool` | `false` | no |
| region | Scaleway region. Defaults to the provider's region when null. | `string` | `null` | no |
| root\_volume\_size\_in\_gb | Root volume size in GB. Scaleway's default applies when null. | `number` | `null` | no |
| root\_volume\_type | Root volume type: `l_ssd` (local), `b_ssd` (legacy block), `sbs_5k` or `sbs_15k` (block storage). | `string` | `null` | no |
| security\_group\_id | Security group applied to the pool's nodes. | `string` | `null` | no |
| size | Node count. With autoscaling enabled this is the initial size only; `min_size` and `max_size` govern thereafter. | `number` | `1` | no |
| startup\_taints | Taints applied while a node starts up and removed once it is ready, for holding pods back until a DaemonSet has initialised the node. | <pre>list(object({<br/>    key    = string<br/>    value  = string<br/>    effect = string<br/>  }))</pre> | `[]` | no |
| tags | Tags applied to the pool. Rendered as `key=value` strings, since Scaleway tags are a list rather than a map. | `map(string)` | `{}` | no |
| taints | Node taints reserving the pool for particular workloads.<br/><br/>Leave at least one pool untainted. Not all of Scaleway's own control-plane addons<br/>are DaemonSets, so tainting every pool in a cluster leaves nothing schedulable for<br/>them and the cluster degrades quietly. | <pre>list(object({<br/>    key    = string<br/>    value  = string<br/>    effect = string<br/>  }))</pre> | `[]` | no |
| upgrade\_policy | Rolling upgrade behaviour for the pool.<br/><br/>Leave both null to inherit Scaleway's defaults. `max_unavailable` must be at<br/>least 1 when set: the API rejects 0 with `upgrade_policy.max_unavailable does<br/>not respect constraint, value must be between 1 and 20`, which is easy to trip<br/>when reaching for "never take a node out of service". | <pre>object({<br/>    max_surge       = optional(number)<br/>    max_unavailable = optional(number)<br/>  })</pre> | `{}` | no |
| wait\_for\_pool\_ready | Block until every node reports ready. Leave false for pools with `min_size = 0`, which may legitimately have no nodes at all. | `bool` | `false` | no |
| zone | Availability zone for this pool's nodes. Pools are zonal; create one pool per zone to spread a cluster across an entire region. | `string` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| current\_size | Node count Scaleway currently reports, which drifts from `size` as the autoscaler acts. |
| id | Composite ID of the pool, in `{region}/{uuid}` form. |
| kubernetes\_version | Kubernetes version running on the pool. |
| name | Pool name. |
| nodes | Nodes currently in the pool, each with its name, status, and public and private addresses. Empty for a pool scaled to zero. |
| status | Pool status reported by Scaleway. |
| uuid | Bare UUID of the pool. |
<!-- END_TF_DOCS -->

## License

Apache 2.0. See [LICENSE](LICENSE).
