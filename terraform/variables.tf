variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "qa", "stg", "prd"], var.environment)
    error_message = "environment must be dev, qa, stg, or prd."
  }
}

variable "build_number" {
  description = "Numeric build number, or 0 to auto-increment"
  type        = string
  default     = "0"

  validation {
    condition     = can(regex("^[0-9]+$", var.build_number))
    error_message = "build_number must contain only digits, or 0 for auto-increment."
  }
}

variable "artifact_path" {
  description = "Optional explicit artifact path; defaults to dist/interview-react-app-<build-number>.zip"
  type        = string
  default     = ""
}

variable "port" {
  description = "Local environment port"
  type        = number
  default     = 3001

  validation {
    condition     = var.port > 0 && var.port < 65536
    error_message = "port must be between 1 and 65535."
  }
}

variable "action" {
  description = "Operation to run: build, deploy, or serve"
  type        = string
  default     = "deploy"

  validation {
    condition     = contains(["build", "deploy", "serve"], var.action)
    error_message = "action must be build, deploy, or serve."
  }
}
