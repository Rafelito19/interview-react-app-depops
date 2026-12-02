terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

resource "azurerm_resource_group" "app" {
  count = var.enabled ? 1 : 0

  name     = "rg-interview-react-app-${var.environment}"
  location = var.location

  tags = {
    application  = "interview-react-app"
    environment  = var.environment
    build_number = var.build_number
  }
}
