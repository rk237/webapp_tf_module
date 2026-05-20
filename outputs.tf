output "name" {
  description = "The name of the Web App"
  value       = module.avm-res-web-site.name
}

output "id" {
  description = "The ID of the Web App"
  value       = module.avm-res-web-site.resource.id
}

output "os_type" {
  description = "The OS type of the Web App"
  value       = module.avm-res-web-site.os_type
}