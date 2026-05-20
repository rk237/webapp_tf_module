
terraform {
  required_version = "~> 1.9"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>4.0.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.5.0"
    }
  }
}
provider "azurerm" {
  features {}
  subscription_id = "7f7ed262-eea9-4e88-8b45-05b72531661e"
  tenant_id       = "Syngenta"
}

locals {
  tags = {
    ProjectName  = "test-internal"
    Env          = "test"
    Owner        = "rahul.singh@syngenta.com"
    BusinessFunction = "Corporate Infrastructure"
    Contact        = "rahul.singh@syngenta.com"
  }
}

data "azurerm_resource_group" "existing_rg" {
  name = var.existing_resource_group_name
}

data "azurerm_virtual_network" "existing_vnet" {
  name                = var.existing_vnet_name
  resource_group_name = data.azurerm_resource_group.existing_rg.name
}

data "azurerm_subnet" "existing_subnet" {
  name                 = var.existing_subnet_name
  virtual_network_name = data.azurerm_virtual_network.existing_vnet.name
  resource_group_name  = data.azurerm_resource_group.existing_rg.name
}

module "avm-res-web-serverfarm" {
  source  = "./terraform-azurerm-avm-res-web-serverfarm"
  #version = "0.2.0"
  # insert the 4 required variables here
  name = var.azurerm_app_service_plan_name
  resource_group_name = data.azurerm_resource_group.existing_rg.name
  location            = data.azurerm_resource_group.existing_rg.location
  os_type             = "Windows"
  sku_name            = "P0v3"
  zone_balancing_enabled = "false"
  #depends_on          = [data.azurerm_resource_group.existing_rg]

}

/*resource "azurerm_service_plan" "example" {
  name                = var.azurerm_app_service_plan_name
  resource_group_name = azurerm_resource_group.existing_rg.name
  location            = azurerm_resource_group.existing_rg.location
  os_type             = "Windows"
  sku_name            = "B1"
  depends_on          = [azurerm_resource_group.existing_rg]
  timeouts {
    create = "2h"
    read   = "30m"
    update = "2h"
    delete = "2h"
  }

  lifecycle {
    create_before_destroy = true
  }
}*/

# Private DNS Zone
/*resource "azurerm_private_dns_zone" "private_dns_zone" {
  name                = "privatelink.azurewebsites.net"
  resource_group_name = azurerm_resource_group.existing_rg.name
  depends_on = [azurerm_resource_group.existing_rg]
}

# Link the Private DNS Zone to the VNet
resource "azurerm_private_dns_zone_virtual_network_link" "dns_zone_link" {
  name                  = "dns-zone-link"
  resource_group_name   = azurerm_resource_group.existing_rg.name
  private_dns_zone_name = azurerm_private_dns_zone.private_dns_zone.name
  virtual_network_id    = data.azurerm_virtual_network.existing_vnet.id
  
}*/

# Private Endpoint
resource "azurerm_private_endpoint" "private_endpoint" {
  name                = "${module.avm-res-web-site.name}-endpoint"
  location            = data.azurerm_resource_group.existing_rg.location
  resource_group_name = data.azurerm_resource_group.existing_rg.name
  subnet_id           = data.azurerm_subnet.existing_subnet.id

  private_service_connection {
    name                           = "${module.avm-res-web-site.name}-privateserviceconnection"
    private_connection_resource_id = module.avm-res-web-site.resource.id
    subresource_names              = ["sites"]
    is_manual_connection           = false
  }

  /*private_dns_zone_group {
    name                 = "privatednszonegroup"
    private_dns_zone_ids = [azurerm_private_dns_zone.private_dns_zone.id]
  }*/
}



module "avm-res-web-site" {
  source  = "./terraform-azurerm-avm-res-web-site"
  #version = "0.13.0"
  # insert the 6 required variables here
  name    = var.azurerm_windows_web_app_name
  resource_group_name = data.azurerm_resource_group.existing_rg.name
  location = data.azurerm_resource_group.existing_rg.location
  service_plan_resource_id  = module.avm-res-web-serverfarm.resource.id
  os_type  = module.avm-res-web-serverfarm.resource.os_type
  public_network_access_enabled = false
  site_config         = {
    minimum_tls_version = "1.2"
  }
  app_settings        = {}
  kind = "webapp"
  tags = local.tags
}
