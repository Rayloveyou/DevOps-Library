variable "project" {
  description = "The project name"
  type        = string
  default     = "Genesis"
}

variable "eks_cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.33"
}

variable "vpc_id" {
  description = "VPC will deploy the cluster"
  type        = string
  default     = ""
}

variable "vpc_private_subnets" {
  description = "Private subnet will deploy node groups"
  type        = list(string)
  default     = []
}

variable "admin_cidrs" {
  description = "List of CIDR blocks to allow access to the EKS cluster endpoint"
  type        = list(string)
  default     = ["222.252.28.142/32"]
}

variable "ssh_key" {
  description = "SSH key name to access the EC2 instances"
  type        = string
  default     = ""
}

variable "iam_cluster_management_role" {
  description = "IAM role ARN for the EKS cluster management"
  type        = string
  default     = ""
}

variable "private_sg_id" {
  description = "The ID of the security group to assign to the private network interface"
  type        = string
  default     = ""
}

variable "public_sg_id" {
  description = "Security group ID for public subnet to allow traffic to worker nodes"
  type        = string
  default     = ""
}

variable "alb_sg_id" {
  description = "Security group ID for ALB to allow traffic to worker nodes"
  type        = string
  default     = ""
}

variable "access_kms_policy_arn" {
  description = "The IAM policy to allow access to the KMS key"
  type        = string
  default     = ""
}

variable "access_ecr_policy_arn" {
  description = "The IAM policy to allow access to ECR"
  type        = string
  default     = ""
}

variable "s3_deploy_policy_arn" {
  description = "The IAM policy to allow sync object to s3"
  type        = string
  default     = ""
}