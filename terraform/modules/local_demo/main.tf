terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

locals {
  deploy_directory = "${var.output_directory}/${var.environment}"
}

resource "local_file" "deployment_manifest" {
  filename = "${local.deploy_directory}/deployment.json"
  content = jsonencode({
    application  = "interview-react-app"
    environment  = var.environment
    build_number = var.build_number
    artifact     = abspath(var.artifact_path)
    local_url    = "http://127.0.0.1:${var.port}"
    deployed_by  = "terraform/local_demo"
    simulated    = true
  })
}

resource "terraform_data" "artifact_validation" {
  input = {
    artifact     = abspath(var.artifact_path)
    build_number = var.build_number
    port         = var.port
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[0-9]+$", var.build_number))
      error_message = "build_number must contain only digits."
    }
  }
}

resource "terraform_data" "stage_artifact" {
  depends_on = [terraform_data.artifact_validation]

  provisioner "local-exec" {
    command = "cd '${abspath("${path.module}/../../..")}' && ENVIRONMENT=${var.environment} ARTIFACT='${abspath(var.artifact_path)}' scripts/deploy.sh"
  }

  triggers_replace = {
    artifact     = abspath(var.artifact_path)
    build_number = var.build_number
    environment  = var.environment
    port         = var.port
  }
}
