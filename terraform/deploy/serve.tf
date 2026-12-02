resource "terraform_data" "serve" {
  depends_on = [module.deployment]

  provisioner "local-exec" {
    command = "cd '${abspath("${path.module}/../..")}' && ENVIRONMENT=${var.environment} PORT=${var.port} scripts/serve.sh >/tmp/interview-react-app-${var.environment}.log 2>&1 &"
  }
}
