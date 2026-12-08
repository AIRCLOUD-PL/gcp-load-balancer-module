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
  name       = "web-lb"
  scope      = "GLOBAL"
  protocol   = "HTTP"

  health_checks = {
    "web" = {
      type         = "HTTP"
      port         = 80
      request_path = "/healthz"
    }
  }

  backends = {
    "web" = {
      health_check_key = "web"
      groups = [
        {
          group = "https://www.googleapis.com/compute/v1/projects/example-project/zones/europe-west1-b/instanceGroups/web-ig"
        }
      ]
    }
  }

  default_backend_key = "web"
}
