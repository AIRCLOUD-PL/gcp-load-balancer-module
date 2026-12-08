terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }
}

provider "google" {
  project = "example-project"
}

module "load_balancer" {
  source = "../../"

  project_id = "example-project"
  name       = "api-lb"
  scope      = "REGIONAL"
  region     = "europe-west1"
  protocol   = "HTTPS"

  ssl_certificates = [
    "https://www.googleapis.com/compute/v1/projects/example-project/regions/europe-west1/sslCertificates/api-cert",
  ]

  health_checks = {
    "api" = {
      type         = "HTTP"
      request_path = "/healthz"
    }
    "static" = {
      type         = "HTTP"
      request_path = "/"
    }
  }

  backends = {
    "api" = {
      health_check_key = "api"
      protocol         = "HTTP"
      timeout_sec      = 15

      # Attached here as a plain self-link string to keep this example
      # self-contained; in practice this comes straight from
      # module.cloud_armor.security_policy_self_link in
      # gcp-cloud-armor-module.
      security_policy = "https://www.googleapis.com/compute/v1/projects/example-project/global/securityPolicies/api-waf-policy"

      groups = [
        {
          group           = "https://www.googleapis.com/compute/v1/projects/example-project/regions/europe-west1/networkEndpointGroups/api-neg"
          max_utilization = 0.8
        }
      ]
    }

    "static" = {
      health_check_key = "static"
      enable_cdn       = true

      groups = [
        {
          group = "https://www.googleapis.com/compute/v1/projects/example-project/regions/europe-west1/networkEndpointGroups/static-neg"
        }
      ]
    }
  }

  default_backend_key = "static"

  host_rules = [
    {
      hosts            = ["api.example.com"]
      path_matcher_key = "api-routes"
    }
  ]

  path_matchers = {
    "api-routes" = {
      default_backend_key = "static"
      path_rules = [
        {
          paths       = ["/api/*"]
          backend_key = "api"
        }
      ]
    }
  }
}
