output "id" {
  description = "Composite ID of the pool, in `{region}/{uuid}` form."
  value       = one(scaleway_k8s_pool.this[*].id)
}

output "uuid" {
  description = "Bare UUID of the pool."
  value       = one([for id in scaleway_k8s_pool.this[*].id : split("/", id)[1]])
}

output "name" {
  description = "Pool name."
  value       = one(scaleway_k8s_pool.this[*].name)
}

output "status" {
  description = "Pool status reported by Scaleway."
  value       = one(scaleway_k8s_pool.this[*].status)
}

output "nodes" {
  description = "Nodes currently in the pool, each with its name, status, and public and private addresses. Empty for a pool scaled to zero."
  value       = one(scaleway_k8s_pool.this[*].nodes)
}

output "current_size" {
  description = "Node count Scaleway currently reports, which drifts from `size` as the autoscaler acts."
  value       = one(scaleway_k8s_pool.this[*].current_size)
}

output "kubernetes_version" {
  description = "Kubernetes version running on the pool."
  value       = one(scaleway_k8s_pool.this[*].version)
}
