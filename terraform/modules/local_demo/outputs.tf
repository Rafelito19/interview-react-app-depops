output "deploy_directory" {
  value = local.deploy_directory
}

output "local_url" {
  value = "http://127.0.0.1:${var.port}"
}

output "manifest_path" {
  value = local_file.deployment_manifest.filename
}
