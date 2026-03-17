# =============================================================================
# NETWORKING MODULE - VPC, SUBNETS, GATEWAYS, ROUTING
# =============================================================================

# =============================================================================
# VPC RESOURCE
# =============================================================================
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-vpc"
  })
}

# =============================================================================
# INTERNET GATEWAY
# =============================================================================
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-igw"
  })
}

# =============================================================================
# PUBLIC SUBNETS (>= 2 cho ALB)
# =============================================================================
resource "aws_subnet" "public" {
  count             = length(var.public_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]
  
  # Enable auto-assign public IP for public subnets
  map_public_ip_on_launch = true

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-public-${var.availability_zones[count.index]}"
    Type = "Public"
  })
}

# =============================================================================
# PRIVATE SUBNETS (cho ECS, RDS, etc.)
# =============================================================================
resource "aws_subnet" "private" {
  count             = length(var.private_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]
  
  # Disable auto-assign public IP for private subnets
  map_public_ip_on_launch = false

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-private-${var.availability_zones[count.index]}"
    Type = "Private"
  })
}

# =============================================================================
# ELASTIC IP FOR NAT GATEWAY
# =============================================================================
resource "aws_eip" "nat" {
  count = var.nat_az_index >= 0 ? 1 : 0
  
  domain = "vpc"
  
  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-nat-eip"
  })
}

# =============================================================================
# NAT GATEWAY (đặt ở AZ được chỉ định)
# =============================================================================
resource "aws_nat_gateway" "main" {
  count = var.nat_az_index >= 0 ? 1 : 0
  
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[var.nat_az_index].id

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-nat-gateway"
  })

  depends_on = [aws_internet_gateway.main]
}

# =============================================================================
# ROUTE TABLES
# =============================================================================

# Public Route Table - Route traffic ra Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-public-rt"
    Type = "Public"
  })
}

# Private Route Table - Route traffic ra NAT Gateway
resource "aws_route_table" "private" {
  count = var.nat_az_index >= 0 ? 1 : 0
  
  vpc_id = aws_vpc.main.id

  # Default route to NAT Gateway
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main[0].id
  }

  # MongoDB Atlas VPC Peering route (optional)
  dynamic "route" {
    for_each = var.mongodb_atlas_peering_connection_id != "" ? [1] : []
    content {
      cidr_block                = var.mongodb_atlas_cidr
      vpc_peering_connection_id = var.mongodb_atlas_peering_connection_id
    }
  }

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-${var.environment}-private-rt"
    Type = "Private"
  })
}



# =============================================================================
# ROUTE TABLE ASSOCIATIONS
# =============================================================================

# Associate public subnets with public route table
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)
  
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Associate private subnets with private route table
resource "aws_route_table_association" "private" {
  count = var.nat_az_index >= 0 ? length(var.private_subnet_cidrs) : 0
  
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[0].id
}

