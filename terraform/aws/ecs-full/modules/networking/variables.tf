# =============================================================================
# NETWORKING MODULE VARIABLES
# =============================================================================

variable "project_name" {
  description = "Tên project (ví dụ: izakaya)"
  type        = string
}

variable "environment" {
  description = "Môi trường (ví dụ: develop, staging, production)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block cho VPC chính"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "List CIDR blocks cho public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "List CIDR blocks cho private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24"]
}

variable "availability_zones" {
  description = "List availability zones để tạo subnets"
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]
}

variable "nat_az_index" {
  description = "Index của availability zone để đặt NAT Gateway (0 = AZ đầu tiên)"
  type        = number
  default     = 0
}

variable "common_tags" {
  description = "Common tags áp dụng cho tất cả resources"
  type        = map(string)
  default     = {}
}

# =============================================================================
# MONGODB ATLAS VPC PEERING VARIABLES
# =============================================================================

variable "mongodb_atlas_peering_connection_id" {
  description = "ID của VPC Peering Connection đến MongoDB Atlas (để trống nếu chưa setup)"
  type        = string
  default     = ""
}

variable "mongodb_atlas_cidr" {
  description = "CIDR block của MongoDB Atlas VPC (thường là 192.168.248.0/21)"
  type        = string
  default     = "192.168.248.0/21"
}