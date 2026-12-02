terraform {
  required_version = ">= 1.6.0"
}

resource "terraform_data" "build" {
  input = {
    build_number = var.build_number
  }

  triggers_replace = {
    run_id = uuid()
  }

  provisioner "local-exec" {
    command = var.build_number == "0" ? "cd '${abspath("${path.module}/../..")}' && make build" : "cd '${abspath("${path.module}/../..")}' && make build BUILD_NUMBER=${var.build_number}"
  }
}

output "build_number" {
  value = var.build_number == "0" ? "automatic" : var.build_number
}
