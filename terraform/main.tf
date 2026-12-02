terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "azurerm" {
  features {}
}

locals {
  artifact_path = abspath("${path.module}/../dist/interview-react-app-${var.build_number}.zip")
}

resource "terraform_data" "build" {
  count = var.action == "build" ? 1 : 0

  input = {
    build_number = var.build_number
  }

  triggers_replace = {
    run_id = uuid()
  }

  provisioner "local-exec" {
    command = var.build_number == "0" ? "cd '${abspath("${path.module}/..")}' && make build" : "cd '${abspath("${path.module}/..")}' && make build BUILD_NUMBER=${var.build_number}"
  }
}

module "deployment" {
  count  = var.action == "deploy" ? 1 : 0
  source = "./modules/local_demo"

  environment      = var.environment
  build_number     = var.build_number
  artifact_path    = local.artifact_path
  output_directory = abspath("${path.module}/../dist/deployments")
  port             = var.port
}

resource "terraform_data" "serve" {
  count = var.action == "serve" ? 1 : 0

  provisioner "local-exec" {
    command = "DEPLOY_DIR='${abspath("${path.module}/../dist/deployments/${var.environment}")}' PORT=${var.port} ENVIRONMENT=${var.environment} '${abspath("${path.module}/../scripts/serve.sh")}' >/tmp/interview-react-app-${var.environment}.log 2>&1 &"
  }
}

module "azure" {
  count  = var.action == "deploy" ? 1 : 0
  source = "./modules/azure"

  environment  = var.environment
  build_number = var.build_number
  location     = "eastus2"
  enabled      = false
}

output "action" {
  value = var.action
}

output "build_number" {
  value = var.build_number
}

output "local_url" {
  value = var.action == "deploy" ? module.deployment[0].local_url : "http://127.0.0.1:${var.port}"
}

output "deploy_directory" {
  value = var.action == "deploy" ? module.deployment[0].deploy_directory : abspath("${path.module}/../dist/deployments/${var.environment}")
}
