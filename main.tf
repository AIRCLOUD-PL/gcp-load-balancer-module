# Google Cloud Load Balancing - regional or global external/internal
# HTTP(S) load balancer: health check(s), backend service(s), URL map,
# target proxy and forwarding rule.
#
# GLOBAL and REGIONAL use different resource types for every layer except
# health checks (google_compute_url_map vs google_compute_region_url_map,
# etc.) - this module picks the right one per var.scope via for_each/count
# and exposes a single, scope-agnostic set of outputs.

locals {
  is_global          = var.scope == "GLOBAL"
  default_port_range = var.protocol == "HTTPS" ? "443" : "80"
  port_range         = coalesce(var.port_range, local.default_port_range)

  backend_self_links = merge(
    { for k, v in google_compute_backend_service.this : k => v.self_link },
    { for k, v in google_compute_region_backend_service.this : k => v.self_link },
  )
  backend_ids = merge(
    { for k, v in google_compute_backend_service.this : k => v.id },
    { for k, v in google_compute_region_backend_service.this : k => v.id },
  )

  url_map_self_link = local.is_global ? google_compute_url_map.this[0].self_link : google_compute_region_url_map.this[0].self_link
  url_map_id        = local.is_global ? google_compute_url_map.this[0].id : google_compute_region_url_map.this[0].id

  target_proxy_self_link = coalesce(
    local.is_global && var.protocol == "HTTP" ? try(google_compute_target_http_proxy.this[0].self_link, null) : null,
    local.is_global && var.protocol == "HTTPS" ? try(google_compute_target_https_proxy.this[0].self_link, null) : null,
    !local.is_global && var.protocol == "HTTP" ? try(google_compute_region_target_http_proxy.this[0].self_link, null) : null,
    !local.is_global && var.protocol == "HTTPS" ? try(google_compute_region_target_https_proxy.this[0].self_link, null) : null,
  )

  forwarding_rule_self_link  = local.is_global ? google_compute_global_forwarding_rule.this[0].self_link : google_compute_forwarding_rule.this[0].self_link
  forwarding_rule_id         = local.is_global ? google_compute_global_forwarding_rule.this[0].id : google_compute_forwarding_rule.this[0].id
  forwarding_rule_ip_address = local.is_global ? google_compute_global_forwarding_rule.this[0].ip_address : google_compute_forwarding_rule.this[0].ip_address
}

# ------------------------------------------------------------------------
# Health checks (a single resource type covers both scopes)
# ------------------------------------------------------------------------

resource "google_compute_health_check" "this" {
  for_each = var.health_checks

  name    = each.key
  project = var.project_id

  check_interval_sec  = each.value.check_interval_sec
  timeout_sec         = each.value.timeout_sec
  healthy_threshold   = each.value.healthy_threshold
  unhealthy_threshold = each.value.unhealthy_threshold

  dynamic "http_health_check" {
    for_each = each.value.type == "HTTP" ? [each.value] : []
    content {
      port         = http_health_check.value.port
      request_path = http_health_check.value.request_path
      host         = http_health_check.value.host
      response     = http_health_check.value.response
    }
  }

  dynamic "https_health_check" {
    for_each = each.value.type == "HTTPS" ? [each.value] : []
    content {
      port         = https_health_check.value.port
      request_path = https_health_check.value.request_path
      host         = https_health_check.value.host
      response     = https_health_check.value.response
    }
  }

  dynamic "http2_health_check" {
    for_each = each.value.type == "HTTP2" ? [each.value] : []
    content {
      port         = http2_health_check.value.port
      request_path = http2_health_check.value.request_path
      host         = http2_health_check.value.host
      response     = http2_health_check.value.response
    }
  }

  dynamic "tcp_health_check" {
    for_each = each.value.type == "TCP" ? [each.value] : []
    content {
      port     = tcp_health_check.value.port
      response = tcp_health_check.value.response
    }
  }

  dynamic "ssl_health_check" {
    for_each = each.value.type == "SSL" ? [each.value] : []
    content {
      port     = ssl_health_check.value.port
      response = ssl_health_check.value.response
    }
  }

  dynamic "grpc_health_check" {
    for_each = each.value.type == "GRPC" ? [each.value] : []
    content {
      port              = grpc_health_check.value.port
      grpc_service_name = grpc_health_check.value.grpc_service_name
    }
  }
}

# ------------------------------------------------------------------------
# Backend services
# ------------------------------------------------------------------------

resource "google_compute_backend_service" "this" {
  for_each = local.is_global ? var.backends : {}

  name    = each.key
  project = var.project_id

  description           = each.value.description
  protocol              = each.value.protocol
  port_name             = each.value.port_name
  timeout_sec           = each.value.timeout_sec
  enable_cdn            = each.value.enable_cdn
  session_affinity      = each.value.session_affinity
  security_policy       = each.value.security_policy
  load_balancing_scheme = var.load_balancing_scheme
  health_checks         = [google_compute_health_check.this[each.value.health_check_key].id]

  dynamic "backend" {
    for_each = each.value.groups
    content {
      group           = backend.value.group
      balancing_mode  = backend.value.balancing_mode
      capacity_scaler = backend.value.capacity_scaler
      max_utilization = backend.value.balancing_mode == "UTILIZATION" ? backend.value.max_utilization : null
    }
  }
}

resource "google_compute_region_backend_service" "this" {
  for_each = local.is_global ? {} : var.backends

  name    = each.key
  project = var.project_id
  region  = var.region

  description           = each.value.description
  protocol              = each.value.protocol
  port_name             = each.value.port_name
  timeout_sec           = each.value.timeout_sec
  enable_cdn            = each.value.enable_cdn
  session_affinity      = each.value.session_affinity
  security_policy       = each.value.security_policy
  load_balancing_scheme = var.load_balancing_scheme
  network               = var.load_balancing_scheme == "INTERNAL_MANAGED" ? var.network : null
  health_checks         = [google_compute_health_check.this[each.value.health_check_key].id]

  dynamic "backend" {
    for_each = each.value.groups
    content {
      group           = backend.value.group
      balancing_mode  = backend.value.balancing_mode
      capacity_scaler = backend.value.capacity_scaler
      max_utilization = backend.value.balancing_mode == "UTILIZATION" ? backend.value.max_utilization : null
    }
  }
}

# ------------------------------------------------------------------------
# URL map
# ------------------------------------------------------------------------

resource "google_compute_url_map" "this" {
  count = local.is_global ? 1 : 0

  name    = "${var.name}-url-map"
  project = var.project_id

  default_service = local.backend_self_links[var.default_backend_key]

  dynamic "host_rule" {
    for_each = var.host_rules
    content {
      hosts        = host_rule.value.hosts
      path_matcher = host_rule.value.path_matcher_key
    }
  }

  dynamic "path_matcher" {
    for_each = var.path_matchers
    content {
      name            = path_matcher.key
      default_service = local.backend_self_links[path_matcher.value.default_backend_key]

      dynamic "path_rule" {
        for_each = path_matcher.value.path_rules
        content {
          paths   = path_rule.value.paths
          service = local.backend_self_links[path_rule.value.backend_key]
        }
      }
    }
  }
}

resource "google_compute_region_url_map" "this" {
  count = local.is_global ? 0 : 1

  name    = "${var.name}-url-map"
  project = var.project_id
  region  = var.region

  default_service = local.backend_self_links[var.default_backend_key]

  dynamic "host_rule" {
    for_each = var.host_rules
    content {
      hosts        = host_rule.value.hosts
      path_matcher = host_rule.value.path_matcher_key
    }
  }

  dynamic "path_matcher" {
    for_each = var.path_matchers
    content {
      name            = path_matcher.key
      default_service = local.backend_self_links[path_matcher.value.default_backend_key]

      dynamic "path_rule" {
        for_each = path_matcher.value.path_rules
        content {
          paths   = path_rule.value.paths
          service = local.backend_self_links[path_rule.value.backend_key]
        }
      }
    }
  }
}

# ------------------------------------------------------------------------
# Target proxy (one of four, chosen by scope x protocol)
# ------------------------------------------------------------------------

resource "google_compute_target_http_proxy" "this" {
  count = local.is_global && var.protocol == "HTTP" ? 1 : 0

  name    = "${var.name}-http-proxy"
  project = var.project_id
  url_map = google_compute_url_map.this[0].id
}

resource "google_compute_target_https_proxy" "this" {
  count = local.is_global && var.protocol == "HTTPS" ? 1 : 0

  name             = "${var.name}-https-proxy"
  project          = var.project_id
  url_map          = google_compute_url_map.this[0].id
  ssl_certificates = var.ssl_certificates
  ssl_policy       = var.ssl_policy
}

resource "google_compute_region_target_http_proxy" "this" {
  count = !local.is_global && var.protocol == "HTTP" ? 1 : 0

  name    = "${var.name}-http-proxy"
  project = var.project_id
  region  = var.region
  url_map = google_compute_region_url_map.this[0].id
}

resource "google_compute_region_target_https_proxy" "this" {
  count = !local.is_global && var.protocol == "HTTPS" ? 1 : 0

  name             = "${var.name}-https-proxy"
  project          = var.project_id
  region           = var.region
  url_map          = google_compute_region_url_map.this[0].id
  ssl_certificates = var.ssl_certificates
}

# ------------------------------------------------------------------------
# Forwarding rule
# ------------------------------------------------------------------------

resource "google_compute_global_forwarding_rule" "this" {
  count = local.is_global ? 1 : 0

  name    = "${var.name}-forwarding-rule"
  project = var.project_id

  target                = local.target_proxy_self_link
  port_range            = local.port_range
  ip_address            = var.ip_address
  load_balancing_scheme = var.load_balancing_scheme
}

resource "google_compute_forwarding_rule" "this" {
  count = local.is_global ? 0 : 1

  name    = "${var.name}-forwarding-rule"
  project = var.project_id
  region  = var.region

  target                = local.target_proxy_self_link
  port_range            = local.port_range
  ip_address            = var.ip_address
  load_balancing_scheme = var.load_balancing_scheme
  network               = var.load_balancing_scheme == "INTERNAL_MANAGED" ? var.network : null
  subnetwork            = var.load_balancing_scheme == "INTERNAL_MANAGED" ? var.subnetwork : null
}
