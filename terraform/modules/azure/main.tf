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

resource "azurerm_container_registry" "app" {
  count = var.enabled ? 1 : 0

  name                = "acrinterview${var.environment}"
  resource_group_name = azurerm_resource_group.app[0].name
  location            = azurerm_resource_group.app[0].location
  sku                 = "Standard"
  admin_enabled       = false
}

resource "azurerm_kubernetes_cluster" "app" {
  count = var.enabled ? 1 : 0

  name                = "aks-interview-${var.environment}"
  location            = azurerm_resource_group.app[0].location
  resource_group_name = azurerm_resource_group.app[0].name
  dns_prefix          = "interview-${var.environment}"

  default_node_pool {
    name       = "default"
    node_count = 2
    vm_size    = var.vm_size
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    application  = "interview-react-app"
    environment  = var.environment
    build_number = var.build_number
  }
}

resource "azurerm_role_assignment" "acr_pull" {
  count = var.enabled ? 1 : 0

  scope                = azurerm_container_registry.app[0].id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.app[0].kubelet_identity[0].object_id
}

output "application_url" {
  value = var.enabled ? azurerm_kubernetes_cluster.app[0].fqdn : null
}

output "container_registry" {
  value = var.enabled ? azurerm_container_registry.app[0].login_server : null
}
