variable "name"        { type = string }
variable "description" { 
    type = string  
    default = "" 
}
variable "kms_key_id"  { 
    type = string  
    default = null 
} # optional, dùng AWS managed key nếu null
variable "tags"        { 
    type = map(string) 
    default = {} 
}

# Khuyến nghị: truyền bằng tfvars, mark sensitive
variable "secret_string_map" {
  description = "Key-value cho secret (sẽ jsonencode). Để rỗng nếu bạn chỉ muốn tạo cái khung secret."
  type        = map(string)
  default     = {}
  sensitive   = true
}