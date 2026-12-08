<p align="center">
  <a href="https://aircloud.com.pl"><img src=".github/assets/banner.png" alt="AIRCLOUD: DevOps, cloud and AI engineering" width="100%"></a>
</p>

# gcp-load-balancer-module

**Google Cloud Load Balancing Terraform module — regional or global external HTTP(S) load balancer, parameterised, google 8.x, CI-validated.**

[![CI](https://github.com/AIRCLOUD-PL/gcp-load-balancer-module/actions/workflows/ci.yml/badge.svg)](https://github.com/AIRCLOUD-PL/gcp-load-balancer-module/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AIRCLOUD-PL/gcp-load-balancer-module?sort=semver)](https://github.com/AIRCLOUD-PL/gcp-load-balancer-module/releases)

This Terraform module creates a Google Cloud HTTP(S) load balancer: health check(s), backend service(s), a URL map, a target proxy and a forwarding rule. A single `scope` input switches between the classic **global** external load balancer (`google_compute_global_forwarding_rule` and friends) and a **regional** external/internal one (`google_compute_forwarding_rule` and its regional siblings) — the two use different resource types at every layer except health checks, which this module hides behind one consistent set of inputs and outputs.

## Features

- **GLOBAL or REGIONAL, One Module**: `scope = "GLOBAL"` builds the classic external HTTP(S) LB; `scope = "REGIONAL"` builds a regional external or internal one (`load_balancing_scheme = "INTERNAL_MANAGED"`) — same inputs, the module picks the matching resource types
- **HTTP or HTTPS**: `protocol` picks the target proxy type; HTTPS requires at least one entry in `ssl_certificates`, checked at plan time
- **Backends and Health Checks as Maps**: Both are `map(object(...))` keyed by a logical name — add or remove one without reordering the rest
- **Host & Path Routing**: Optional `host_rules` + `path_matchers`, each entry referencing a backend by its logical key
- **Cloud Armor Integration Point**: `backends[*].security_policy` takes a `google_compute_security_policy` self-link directly — pair with [`gcp-cloud-armor-module`](https://github.com/AIRCLOUD-PL/gcp-cloud-armor-module)
- **Referential Integrity, Enforced at Plan Time**: every cross-reference between `backends`, `health_checks`, `host_rules`, `path_matchers` and `default_backend_key` is checked with a `check` block, so a typo'd key fails at `terraform plan`, not at `apply` against a real API

## Usage

Pin the module to a release tag:

```hcl
module "load_balancer" {
  source = "git::https://github.com/AIRCLOUD-PL/gcp-load-balancer-module.git?ref=v1.0.0"

  project_id = "my-gcp-project"
  name        = "web-lb"
  scope       = "GLOBAL"
  protocol    = "HTTP"

  health_checks = {
    "web" = {
      type         = "HTTP"
      request_path = "/healthz"
    }
  }

  backends = {
    "web" = {
      health_check_key = "web"
      groups = [
        { group = "<instance-group-or-NEG-self-link>" }
      ]
    }
  }

  default_backend_key = "web"
}
```

All inputs and outputs are listed in the generated reference below ([Inputs](#inputs), [Outputs](#outputs)). Worked examples live in [`examples/`](examples/):

- [Basic](./examples/basic/) — global HTTP load balancer, one backend, no routing rules
- [Complete](./examples/complete/) — regional HTTPS load balancer with host/path-based routing between two backends, Cloud CDN on one of them, and a Cloud Armor security policy attached to the other

## Security Features

- **HTTPS Enforced to Have a Certificate**: `var.protocol = "HTTPS"` with an empty `ssl_certificates` fails at plan time rather than producing a broken proxy
- **Cloud Armor as a First-Class Input**: `backends[*].security_policy` is designed to be fed directly from `gcp-cloud-armor-module`'s output, so WAF/DDoS protection is one module composition away rather than a manual follow-up step
- **Internal-Only Option**: `scope = "REGIONAL"` with `load_balancing_scheme = "INTERNAL_MANAGED"` builds an internal load balancer with no public IP, for east-west traffic that shouldn't reach the internet
- **No Implicit Wildcard Routing**: Every path/host rule must name a real backend key; there is no silent catch-all beyond the explicit `default_backend_key`

This module assumes health checks are satisfied by GCP's global (non-regional) `google_compute_health_check` resource for both scopes, which GCP accepts for regional backend services; it does not create `google_compute_region_health_check` resources.

## Contributing

See the [catalog-wide contribution guide](https://github.com/AIRCLOUD-PL/.github/blob/main/.github/CONTRIBUTING.md) — this repo inherits it automatically and doesn't need its own copy.

## License

MIT — see [LICENSE](LICENSE).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 8.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | 8.12.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [google_compute_backend_service.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_backend_service) | resource |
| [google_compute_forwarding_rule.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_forwarding_rule) | resource |
| [google_compute_global_forwarding_rule.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_global_forwarding_rule) | resource |
| [google_compute_health_check.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_health_check) | resource |
| [google_compute_region_backend_service.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_region_backend_service) | resource |
| [google_compute_region_target_http_proxy.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_region_target_http_proxy) | resource |
| [google_compute_region_target_https_proxy.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_region_target_https_proxy) | resource |
| [google_compute_region_url_map.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_region_url_map) | resource |
| [google_compute_target_http_proxy.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_target_http_proxy) | resource |
| [google_compute_target_https_proxy.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_target_https_proxy) | resource |
| [google_compute_url_map.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_url_map) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_backends"></a> [backends](#input\_backends) | Map of backend services, keyed by logical name and referenced from default\_backend\_key, path\_matchers[*] and host\_rules[*] | <pre>map(object({<br/>    description      = optional(string, null)<br/>    health_check_key = string<br/>    protocol         = optional(string, "HTTP")<br/>    port_name        = optional(string, "http")<br/>    timeout_sec      = optional(number, 30)<br/>    enable_cdn       = optional(bool, false)<br/>    session_affinity = optional(string, "NONE")<br/><br/>    # Self-link of a google_compute_security_policy (e.g. from<br/>    # gcp-cloud-armor-module). Null attaches no Cloud Armor policy.<br/>    security_policy = optional(string, null)<br/><br/>    groups = list(object({<br/>      group           = string<br/>      balancing_mode  = optional(string, "UTILIZATION")<br/>      capacity_scaler = optional(number, 1.0)<br/>      max_utilization = optional(number, 0.8)<br/>    }))<br/>  }))</pre> | n/a | yes |
| <a name="input_default_backend_key"></a> [default\_backend\_key](#input\_default\_backend\_key) | Key into var.backends used as the URL map's default\_service | `string` | n/a | yes |
| <a name="input_health_checks"></a> [health\_checks](#input\_health\_checks) | Map of health checks, keyed by logical name and referenced from backends[*].health\_check\_key | <pre>map(object({<br/>    type                = string<br/>    port                = optional(number, null)<br/>    request_path        = optional(string, "/")<br/>    host                = optional(string, null)<br/>    response            = optional(string, null)<br/>    grpc_service_name   = optional(string, null)<br/>    check_interval_sec  = optional(number, 5)<br/>    timeout_sec         = optional(number, 5)<br/>    healthy_threshold   = optional(number, 2)<br/>    unhealthy_threshold = optional(number, 2)<br/>  }))</pre> | n/a | yes |
| <a name="input_host_rules"></a> [host\_rules](#input\_host\_rules) | Optional host-based routing rules, each pointing at a key in var.path\_matchers | <pre>list(object({<br/>    hosts            = list(string)<br/>    path_matcher_key = string<br/>  }))</pre> | `[]` | no |
| <a name="input_ip_address"></a> [ip\_address](#input\_ip\_address) | A reserved static IP address (or its self-link) to assign to the forwarding rule. Null lets GCP assign an ephemeral one | `string` | `null` | no |
| <a name="input_load_balancing_scheme"></a> [load\_balancing\_scheme](#input\_load\_balancing\_scheme) | EXTERNAL\_MANAGED (recommended) or EXTERNAL for the classic external LB; EXTERNAL\_MANAGED or INTERNAL\_MANAGED for a regional LB | `string` | `"EXTERNAL_MANAGED"` | no |
| <a name="input_name"></a> [name](#input\_name) | Base name for the load balancer's own resources (URL map, target proxy, forwarding rule). Health checks and backend services are named from their map keys instead | `string` | n/a | yes |
| <a name="input_network"></a> [network](#input\_network) | Self-link of the VPC network. Required for a REGIONAL backend service/forwarding rule using an INTERNAL\_MANAGED scheme | `string` | `null` | no |
| <a name="input_path_matchers"></a> [path\_matchers](#input\_path\_matchers) | Map of path matchers, keyed by logical name, referenced from var.host\_rules[*].path\_matcher\_key | <pre>map(object({<br/>    default_backend_key = string<br/>    path_rules = optional(list(object({<br/>      paths       = list(string)<br/>      backend_key = string<br/>    })), [])<br/>  }))</pre> | `{}` | no |
| <a name="input_port_range"></a> [port\_range](#input\_port\_range) | Port range for the forwarding rule. Null defaults to "80" for HTTP or "443" for HTTPS | `string` | `null` | no |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | ID of the GCP project where the load balancer will be created | `string` | n/a | yes |
| <a name="input_protocol"></a> [protocol](#input\_protocol) | Frontend protocol terminated at the target proxy: HTTP or HTTPS | `string` | `"HTTP"` | no |
| <a name="input_region"></a> [region](#input\_region) | Region for all regional resources. Required when scope = REGIONAL, ignored otherwise | `string` | `null` | no |
| <a name="input_scope"></a> [scope](#input\_scope) | GLOBAL for the classic external HTTP(S) load balancer (google\_compute\_global\_forwarding\_rule and friends), REGIONAL for a regional external/internal HTTP(S) load balancer | `string` | `"GLOBAL"` | no |
| <a name="input_ssl_certificates"></a> [ssl\_certificates](#input\_ssl\_certificates) | Self-links of SSL certificates to attach to the target HTTPS proxy. Required (non-empty) when protocol = HTTPS | `list(string)` | `[]` | no |
| <a name="input_ssl_policy"></a> [ssl\_policy](#input\_ssl\_policy) | Self-link of a google\_compute\_ssl\_policy to enforce a minimum TLS version/profile on the target HTTPS proxy. Null leaves GCP's default | `string` | `null` | no |
| <a name="input_subnetwork"></a> [subnetwork](#input\_subnetwork) | Self-link of the subnetwork for the regional forwarding rule. Required for scope = REGIONAL with an INTERNAL\_MANAGED scheme | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_backend_service_ids"></a> [backend\_service\_ids](#output\_backend\_service\_ids) | Map of backend logical names to their full resource IDs |
| <a name="output_backend_service_self_links"></a> [backend\_service\_self\_links](#output\_backend\_service\_self\_links) | Map of backend logical names to their self-links |
| <a name="output_forwarding_rule_id"></a> [forwarding\_rule\_id](#output\_forwarding\_rule\_id) | The ID of the forwarding rule |
| <a name="output_forwarding_rule_ip_address"></a> [forwarding\_rule\_ip\_address](#output\_forwarding\_rule\_ip\_address) | The IP address assigned to the forwarding rule (static if var.ip\_address was set, ephemeral otherwise) |
| <a name="output_forwarding_rule_self_link"></a> [forwarding\_rule\_self\_link](#output\_forwarding\_rule\_self\_link) | The self-link of the forwarding rule |
| <a name="output_health_check_ids"></a> [health\_check\_ids](#output\_health\_check\_ids) | Map of health check logical names to their IDs |
| <a name="output_target_proxy_self_link"></a> [target\_proxy\_self\_link](#output\_target\_proxy\_self\_link) | The self-link of the target HTTP(S) proxy actually created for this scope/protocol combination |
| <a name="output_url_map_id"></a> [url\_map\_id](#output\_url\_map\_id) | The ID of the URL map |
| <a name="output_url_map_self_link"></a> [url\_map\_self\_link](#output\_url\_map\_self\_link) | The self-link of the URL map |
<!-- END_TF_DOCS -->

---

## Part of the AIRCLOUD Terraform module catalog

Browse all modules with usage snippets in the [module catalog](https://aircloud-pl.github.io/) or on [github.com/AIRCLOUD-PL](https://github.com/AIRCLOUD-PL). Built and maintained by [AIRCLOUD](https://aircloud.com.pl): DevOps, cloud and AI engineering. Need a hand with GCP landing zones or platform engineering? See [aircloud.com.pl/consulting](https://aircloud.com.pl/consulting).
