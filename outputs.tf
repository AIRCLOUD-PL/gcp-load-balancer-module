output "backend_service_ids" {
  description = "Map of backend logical names to their full resource IDs"
  value       = local.backend_ids
}

output "backend_service_self_links" {
  description = "Map of backend logical names to their self-links"
  value       = local.backend_self_links
}

output "health_check_ids" {
  description = "Map of health check logical names to their IDs"
  value       = { for k, v in google_compute_health_check.this : k => v.id }
}

output "url_map_id" {
  description = "The ID of the URL map"
  value       = local.url_map_id
}

output "url_map_self_link" {
  description = "The self-link of the URL map"
  value       = local.url_map_self_link
}

output "target_proxy_self_link" {
  description = "The self-link of the target HTTP(S) proxy actually created for this scope/protocol combination"
  value       = local.target_proxy_self_link
}

output "forwarding_rule_id" {
  description = "The ID of the forwarding rule"
  value       = local.forwarding_rule_id
}

output "forwarding_rule_self_link" {
  description = "The self-link of the forwarding rule"
  value       = local.forwarding_rule_self_link
}

output "forwarding_rule_ip_address" {
  description = "The IP address assigned to the forwarding rule (static if var.ip_address was set, ephemeral otherwise)"
  value       = local.forwarding_rule_ip_address
}
