variable "environment" {
  description = "Target deployment environment"
  type        = string

  validation {
    condition     = contains(["dev", "qa", "stg", "prd"], var.environment)
    error_message = "environment must be dev, qa, stg, or prd."
  }
}

variable "port" {
  description = "Local server port"
  type        = number

  validation {
    condition     = var.port > 0 && var.port < 65536
    error_message = "port must be between 1 and 65535."
  }
}
