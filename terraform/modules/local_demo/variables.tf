variable "environment" {
  description = "Deployment environment name"
  type        = string
  validation {
    condition     = contains(["dev", "qa", "stg", "prd"], var.environment)
    error_message = "environment must be dev, qa, stg, or prd."
  }
}

variable "build_number" {
  description = "Manually selected numeric build number"
  type        = string
  validation {
    condition     = can(regex("^[0-9]+$", var.build_number))
    error_message = "build_number must contain only digits."
  }
}

variable "artifact_path" {
  description = "Absolute path to the versioned ZIP artifact"
  type        = string
}

variable "output_directory" {
  description = "Local deployment root"
  type        = string
}

variable "port" {
  description = "Local HTTP server port"
  type        = number
  validation {
    condition     = var.port > 0 && var.port < 65536
    error_message = "port must be between 1 and 65535."
  }
}
