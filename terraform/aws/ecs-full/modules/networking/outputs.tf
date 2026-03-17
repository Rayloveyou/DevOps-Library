# =============================================================================
# NETWORKING MODULE OUTPUTS
# =============================================================================

# =============================================================================
# VPC OUTPUTS
# =============================================================================
output "vpc_id"         { value = aws_vpc.main.id }
output "vpc_cidr_block" { value = aws_vpc.main.cidr_block }

# =============================================================================
# SUBNET OUTPUTS
# =============================================================================
# IDs dưới dạng list (giữ đúng thứ tự theo var.public_subnet_cidrs / var.private_subnet_cidrs)
output "public_subnet_ids"  { value = [for s in aws_subnet.public  : s.id] }
output "private_subnet_ids" { value = [for s in aws_subnet.private : s.id] }

# CIDR của từng subnet (nếu bạn cần)
output "public_subnet_cidrs"  { value = [for s in aws_subnet.public  : s.cidr_block] }
output "private_subnet_cidrs" { value = [for s in aws_subnet.private : s.cidr_block] }

# =============================================================================
# GATEWAY & ROUTE TABLE OUTPUTS
# =============================================================================
output "internet_gateway_id"   { value = aws_internet_gateway.main.id }
output "nat_gateway_id"        { value = aws_nat_gateway.main[0].id }
output "nat_gateway_public_ip" { value = aws_eip.nat[0].public_ip }
output "public_route_table_id" { value = aws_route_table.public.id }
output "private_route_table_id"{ value = aws_route_table.private[0].id }

# Test VPC peering outputs đã được xóa