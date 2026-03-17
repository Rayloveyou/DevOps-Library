# =============================================================================
# ECR MODULE - ELASTIC CONTAINER REGISTRY
# =============================================================================

# =============================================================================
# ECR REPOSITORY
# =============================================================================
resource "aws_ecr_repository" "this" {
  # Repository name (phải unique trong region)
  name = var.name
  
  # Image tag mutability - MUTABLE cho phép overwrite tags
  image_tag_mutability = "MUTABLE"
  
  # Force delete repository khi destroy (cẩn thận với production)
  force_delete = true

  tags = merge(var.tags, {
    Name = var.name
    Type = "ECR"
  })
}

# =============================================================================
# ECR LIFECYCLE POLICY
# =============================================================================
resource "aws_ecr_lifecycle_policy" "this" {
  repository = aws_ecr_repository.this.name
  
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 30 images to save storage costs"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 30
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}