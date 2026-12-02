terraform {
  required_version = ">= 1.6.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "terraform_data" "promotion_validation" {
  input = {
    environment  = var.environment
    build_number = local.promoted_build_number
  }

  lifecycle {
    precondition {
      condition     = fileexists(local.latest_build_file)
      error_message = "No latest build found. Run the build Terraform root first."
    }

    precondition {
      condition     = can(regex("^[1-9][0-9]*$", local.dev_build_number))
      error_message = "dist/latest-build.txt must contain a positive numeric build number."
    }

    precondition {
      condition     = var.environment == "dev" || local.promoted_build_number != ""
      error_message = "Cannot promote: the previous environment has no deployment for this build."
    }
  }
}

module "deployment" {
  source = "../modules/local_demo"

  depends_on = [terraform_data.promotion_validation]

  environment      = var.environment
  build_number     = local.promoted_build_number
  artifact_path    = abspath("${path.module}/../../dist/interview-react-app-${local.promoted_build_number}.zip")
  output_directory = abspath("${path.module}/../../dist/deployments")
  port             = var.port
}

output "environment" {
  value = var.environment
}

output "build_number" {
  value = local.promoted_build_number
}

output "local_url" {
  value = module.deployment.local_url
}

locals {
  repository_root   = abspath("${path.module}/../..")
  latest_build_file = "${local.repository_root}/dist/latest-build.txt"
  dev_manifest      = "${local.repository_root}/dist/deployments/dev/deployment.json"
  qa_manifest       = "${local.repository_root}/dist/deployments/qa/deployment.json"
  stg_manifest      = "${local.repository_root}/dist/deployments/stg/deployment.json"

  dev_build_number = trimspace(file(local.latest_build_file))

  promoted_build_number = var.environment == "dev" ? local.dev_build_number : (
    var.environment == "qa" ? try(jsondecode(file(local.dev_manifest)).artifact_version, "") : (
      var.environment == "stg" ? try(jsondecode(file(local.qa_manifest)).artifact_version, "") : (
        var.environment == "prd" ? try(jsondecode(file(local.stg_manifest)).artifact_version, "") : ""
      )
    )
  )
}
