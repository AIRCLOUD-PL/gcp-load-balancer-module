variable "project_id" {
  description = "ID of the GCP project where the load balancer will be created"
  type        = string
}

variable "name" {
  description = "Base name for the load balancer's own resources (URL map, target proxy, forwarding rule). Health checks and backend services are named from their map keys instead"
  type        = string
}

variable "scope" {
  description = "GLOBAL for the classic external HTTP(S) load balancer (google_compute_global_forwarding_rule and friends), REGIONAL for a regional external/internal HTTP(S) load balancer"
  type        = string
  default     = "GLOBAL"

  validation {
    condition     = contains(["GLOBAL", "REGIONAL"], var.scope)
    error_message = "scope must be GLOBAL or REGIONAL."
  }
}

variable "region" {
  description = "Region for all regional resources. Required when scope = REGIONAL, ignored otherwise"
  type        = string
  default     = null
}

variable "protocol" {
  description = "Frontend protocol terminated at the target proxy: HTTP or HTTPS"
  type        = string
  default     = "HTTP"

  validation {
    condition     = contains(["HTTP", "HTTPS"], var.protocol)
    error_message = "protocol must be HTTP or HTTPS."
  }
}

variable "ssl_certificates" {
  description = "Self-links of SSL certificates to attach to the target HTTPS proxy. Required (non-empty) when protocol = HTTPS"
  type        = list(string)
  default     = []
}

variable "ssl_policy" {
  description = "Self-link of a google_compute_ssl_policy to enforce a minimum TLS version/profile on the target HTTPS proxy. Null leaves GCP's default"
  type        = string
  default     = null
}

variable "load_balancing_scheme" {
  description = "EXTERNAL_MANAGED (recommended) or EXTERNAL for the classic external LB; EXTERNAL_MANAGED or INTERNAL_MANAGED for a regional LB"
  type        = string
  default     = "EXTERNAL_MANAGED"

  validation {
    condition     = contains(["EXTERNAL_MANAGED", "EXTERNAL", "INTERNAL_MANAGED"], var.load_balancing_scheme)
    error_message = "load_balancing_scheme must be one of EXTERNAL_MANAGED, EXTERNAL, INTERNAL_MANAGED."
  }
}

variable "network" {
  description = "Self-link of the VPC network. Required for a REGIONAL backend service/forwarding rule using an INTERNAL_MANAGED scheme"
  type        = string
  default     = null
}

variable "subnetwork" {
  description = "Self-link of the subnetwork for the regional forwarding rule. Required for scope = REGIONAL with an INTERNAL_MANAGED scheme"
  type        = string
  default     = null
}

variable "ip_address" {
  description = "A reserved static IP address (or its self-link) to assign to the forwarding rule. Null lets GCP assign an ephemeral one"
  type        = string
  default     = null
}

variable "port_range" {
  description = "Port range for the forwarding rule. Null defaults to \"80\" for HTTP or \"443\" for HTTPS"
  type        = string
  default     = null
}

variable "health_checks" {
  description = "Map of health checks, keyed by logical name and referenced from backends[*].health_check_key"
  type = map(object({
    type                = string
    port                = optional(number, null)
    request_path        = optional(string, "/")
    host                = optional(string, null)
    response            = optional(string, null)
    grpc_service_name   = optional(string, null)
    check_interval_sec  = optional(number, 5)
    timeout_sec         = optional(number, 5)
    healthy_threshold   = optional(number, 2)
    unhealthy_threshold = optional(number, 2)
  }))

  validation {
    condition = alltrue([
      for k, v in var.health_checks : contains(["HTTP", "HTTPS", "HTTP2", "TCP", "SSL", "GRPC"], v.type)
    ])
    error_message = "Every health check's type must be one of HTTP, HTTPS, HTTP2, TCP, SSL, GRPC."
  }
}

variable "backends" {
  description = "Map of backend services, keyed by logical name and referenced from default_backend_key, path_matchers[*] and host_rules[*]"
  type = map(object({
    description      = optional(string, null)
    health_check_key = string
    protocol         = optional(string, "HTTP")
    port_name        = optional(string, "http")
    timeout_sec      = optional(number, 30)
    enable_cdn       = optional(bool, false)
    session_affinity = optional(string, "NONE")

    # Self-link of a google_compute_security_policy (e.g. from
    # gcp-cloud-armor-module). Null attaches no Cloud Armor policy.
    security_policy = optional(string, null)

    groups = list(object({
      group           = string
      balancing_mode  = optional(string, "UTILIZATION")
      capacity_scaler = optional(number, 1.0)
      max_utilization = optional(number, 0.8)
    }))
  }))

  validation {
    condition = alltrue([
      for k, v in var.backends : contains(["HTTP", "HTTPS", "HTTP2"], v.protocol)
    ])
    error_message = "Every backend's protocol must be one of HTTP, HTTPS, HTTP2."
  }
}

variable "default_backend_key" {
  description = "Key into var.backends used as the URL map's default_service"
  type        = string
}

variable "host_rules" {
  description = "Optional host-based routing rules, each pointing at a key in var.path_matchers"
  type = list(object({
    hosts            = list(string)
    path_matcher_key = string
  }))
  default = []
}

variable "path_matchers" {
  description = "Map of path matchers, keyed by logical name, referenced from var.host_rules[*].path_matcher_key"
  type = map(object({
    default_backend_key = string
    path_rules = optional(list(object({
      paths       = list(string)
      backend_key = string
    })), [])
  }))
  default = {}
}

# Cross-map referential integrity between backends/health_checks/path_matchers
# can't be expressed in a `validation` block without referencing another
# variable, so it's enforced here instead.
check "cross_references_are_valid" {
  assert {
    condition     = var.scope != "REGIONAL" || var.region != null
    error_message = "var.region is required when var.scope = \"REGIONAL\"."
  }

  assert {
    condition     = var.protocol != "HTTPS" || length(var.ssl_certificates) > 0
    error_message = "var.ssl_certificates must be non-empty when var.protocol = \"HTTPS\"."
  }

  assert {
    condition = alltrue([
      for k, v in var.backends : contains(keys(var.health_checks), v.health_check_key)
    ])
    error_message = "Every backends[*].health_check_key must match a key in var.health_checks."
  }

  assert {
    condition     = contains(keys(var.backends), var.default_backend_key)
    error_message = "var.default_backend_key must match a key in var.backends."
  }

  assert {
    condition = alltrue([
      for k, v in var.host_rules : contains(keys(var.path_matchers), v.path_matcher_key)
    ])
    error_message = "Every host_rules[*].path_matcher_key must match a key in var.path_matchers."
  }

  assert {
    condition = alltrue(flatten([
      for k, v in var.path_matchers : concat(
        [contains(keys(var.backends), v.default_backend_key)],
        [for pr in v.path_rules : contains(keys(var.backends), pr.backend_key)]
      )
    ]))
    error_message = "Every path_matchers[*].default_backend_key and path_rules[*].backend_key must match a key in var.backends."
  }
}
