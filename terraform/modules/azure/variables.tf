variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "build_number" {
  description = "Promoted build number"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus2"
}

variable "enabled" {
  description = "Create Azure resources"
  type        = bool
  default     = false
}

variable "vm_size" {
  description = "AKS node VM size"
  type        = string
  default     = "Standard_B2s"
}
