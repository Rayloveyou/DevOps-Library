output "secret_name" {
  value = {for secret in google_secret_manager_secret.app_secret : split("/",secret.name)[3] => secret.name} 
}

output "secret_id" {
  value = {for secret in google_secret_manager_secret.app_secret : split("/",secret.name)[3] => secret.id}
}