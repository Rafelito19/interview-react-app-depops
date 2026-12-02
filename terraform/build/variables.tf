variable "build_number" {
  description = "Optional explicit build number; omit or use 0 to increment automatically"
  type        = string
  default     = "0"

  validation {
    condition     = can(regex("^[0-9]+$", var.build_number))
    error_message = "build_number must contain only digits."
  }
}
