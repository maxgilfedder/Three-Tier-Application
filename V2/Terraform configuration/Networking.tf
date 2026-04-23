## VPC ##


resource "aws_vpc" "ThreeTierWebApp" {
  cidr_block       = var.vpc_cidr
  instance_tenancy = "default"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "ThreeTierWebApp-VPC"
  }
}



## Subnets ##

# Check with AZs are availabe in the current region.
data "aws_availability_zones" "available" {
  state = "available"
}

# Public subnets in two availability zones for high availability
# cidrsubnet function is used to calculate the CIDR block for each subnet based on the VPC CIDR and the number of subnets needed. This is opposed to hardcoding the CIDR blocks, which can lead to errors and inflexibility. By using cidrsubnet, we can easily adjust the number of subnets or the size of each subnet without having to manually calculate and update the CIDR blocks.
# data.aws_availability_zones.available.names[0] is used to dynamically assign the availability zone for each subnet based on the available AZs in the region rather than it being hardcoded in.
resource "aws_subnet" "PublicSubnet1-WebTier" {
  vpc_id     = aws_vpc.ThreeTierWebApp.id
  cidr_block = cidrsubnet(var.vpc_cidr, 8, 0)
  availability_zone = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "PublicSubnet1-WebTier"
  }
}

resource "aws_subnet" "PublicSubnet2-WebTier" {
  vpc_id     = aws_vpc.ThreeTierWebApp.id
  cidr_block = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "PublicSubnet2-WebTier"
  }
}

# Private subnets in two availability zones for high availability.

resource "aws_subnet" "PrivateSubnet1-AppTier" {
  vpc_id     = aws_vpc.ThreeTierWebApp.id
  cidr_block = cidrsubnet(var.vpc_cidr, 8, 2)
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "PrivateSubnet1-AppTier"
  }
}

resource "aws_subnet" "PrivateSubnet2-AppTier" {
  vpc_id     = aws_vpc.ThreeTierWebApp.id
  cidr_block = cidrsubnet(var.vpc_cidr, 8, 3)
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "PrivateSubnet2-AppTier"
  }
}

resource "aws_subnet" "PrivateSubnet3-DatabaseTier" {
  vpc_id     = aws_vpc.ThreeTierWebApp.id
  cidr_block = cidrsubnet(var.vpc_cidr, 8, 4)
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "PrivateSubnet3-DatabaseTier"
  }
}

resource "aws_subnet" "PrivateSubnet4-DatabaseTier" {
  vpc_id     = aws_vpc.ThreeTierWebApp.id
  cidr_block = cidrsubnet(var.vpc_cidr, 8, 5)
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "PrivateSubnet4-DatabaseTier"
  }
}







## NAT Gateway and Internet Gateway ##


# NAT Gateway in the public subnet to allow the instances in the private subnets to access the internet in a secure way. A Elastic IP address is assocaited with the NAT Gateway to keep the IP of the private instances secure and not exposed to the internet. The NAT Gateway is associated with the public subnet to allow it to route traffic from the private subnets to the internet via the Internet Gateway.
resource "aws_nat_gateway" "NatGatewayPublicSubnet1" {
  allocation_id = aws_eip.NatGatewayEIPPublicSubnet1.id
  subnet_id     = aws_subnet.PublicSubnet1-WebTier.id

  tags = {
    Name = "NatGatewayPublicSubnet1"
  }
}

resource "aws_eip" "NatGatewayEIPPublicSubnet1" {
  domain = "vpc"

  tags = {
    Name = "NatGatewayEIPPublicSubnet1"
  }
}

# Internet Gateway for the VPC to allow internet access for public subnets and ALB
resource "aws_internet_gateway" "InternetGatewayThreeTierWebApp" {
  vpc_id = aws_vpc.ThreeTierWebApp.id

  tags = {
    Name = "ThreeTierWebApp-InternetGateway"
  }
}







## Route Tables ##



# Route table for the private subnets to route traffic to the NAT Gateway in the public subnet. This allows the instances in the private subnets to access the internet for updates and other necessary functions without exposing them directly to the internet.
resource "aws_route_table" "ThreeTierWebAppRouteTablePrivate" {
  vpc_id = aws_vpc.ThreeTierWebApp.id
  route {
    cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.NatGatewayPublicSubnet1.id
  }

  tags = {
    Name = "PrivateRouteTable"
  }
}
resource "aws_route_table_association" "PrivateSubnet1Association" {
  subnet_id      = aws_subnet.PrivateSubnet1-AppTier.id
  route_table_id = aws_route_table.ThreeTierWebAppRouteTablePrivate.id
}

resource "aws_route_table_association" "PrivateSubnet2Association" {
  subnet_id      = aws_subnet.PrivateSubnet2-AppTier.id
  route_table_id = aws_route_table.ThreeTierWebAppRouteTablePrivate.id
}

resource "aws_route_table_association" "PrivateSubnet3Association" {
  subnet_id      = aws_subnet.PrivateSubnet3-DatabaseTier.id
  route_table_id = aws_route_table.ThreeTierWebAppRouteTablePrivate.id
}

resource "aws_route_table_association" "PrivateSubnet4Association" {
  subnet_id      = aws_subnet.PrivateSubnet4-DatabaseTier.id
  route_table_id = aws_route_table.ThreeTierWebAppRouteTablePrivate.id
}



# Create an empty route table for this VPC. The following aws_route and aws_route_table_association work to make the public subnets accessible from the internet via the Internet Gateway.
resource "aws_route_table" "ThreeTierWebAppRouteTablePublic" {
  vpc_id = aws_vpc.ThreeTierWebApp.id

  tags = {
    Name = "PublicRouteTable"
  }
}
resource "aws_route" "PublicRoute" {
  route_table_id         = aws_route_table.ThreeTierWebAppRouteTablePublic.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.InternetGatewayThreeTierWebApp.id
}

resource "aws_route_table_association" "PublicSubnet1Association" {
  subnet_id      = aws_subnet.PublicSubnet1-WebTier.id
  route_table_id = aws_route_table.ThreeTierWebAppRouteTablePublic.id
}

resource "aws_route_table_association" "PublicSubnet2Association" {
  subnet_id      = aws_subnet.PublicSubnet2-WebTier.id
  route_table_id = aws_route_table.ThreeTierWebAppRouteTablePublic.id
}




## SSL Certificate ##

resource "aws_acm_certificate" "SSLCertificate" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  tags = {
    Name = "SSLCertificate"
  }
}








## Security Groups ##


# ALB Security Group to allow HTTP and HTTPS traffic from the internet to the internet facing ALB. This security group is associated with the ALB to ensure that only the necessary traffic is allowed to reach the ALB, while all other traffic is blocked for security purposes.

resource "aws_security_group" "ALBSecurityGroupPublic" {
  name        = "ALBSecurityGroupPublic"
  description = "Allow HTTP and HTTPS traffic from the internet to the ALB"
  vpc_id      = aws_vpc.ThreeTierWebApp.id

  tags = {
    Name = "ALBSecurityGroupPublic"
  }
}

resource "aws_security_group_rule" "ALB_Ingress_HTTP" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.ALBSecurityGroupPublic.id
}

resource "aws_security_group_rule" "ALB_Ingress_HTTPS" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.ALBSecurityGroupPublic.id
}

# Port 80 HTTP is allowed here for health checks
resource "aws_security_group_rule" "ALB_to_Web_Egress" {
  type                     = "egress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = aws_security_group.ALBSecurityGroupPublic.id
  source_security_group_id = aws_security_group.WebTierSecurityGroup.id
}




# Web tier Security Group that only allows traffic in from the internet facing ALB. Only allows the EC2 insatnces in the We Tier to receieve HTTP traffic.
# Referncing a Security Group in the ingress rules of another Security group is called "Security Group Referencing" and means that this SG will only accept traffic from port 80 and if it is also from the ALBSecurityGroupPublic SG.
resource "aws_security_group" "WebTierSecurityGroup" {
  name        = "WebTierSecurityGroup"
  description = "Allow traffic from the internet facing ALB to the web tier instances"
  vpc_id      = aws_vpc.ThreeTierWebApp.id
  tags = {
    Name = "WebTierSecurityGroup"
  }
}

# Traffic from Public ALB to the web Tier after SSL termination for HTTP traffic
resource "aws_security_group_rule" "Web_Ingress_From_ALB" {
  type                     = "ingress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = aws_security_group.WebTierSecurityGroup.id
  source_security_group_id = aws_security_group.ALBSecurityGroupPublic.id
}

# Internal VPC Health Checks
resource "aws_security_group_rule" "Web_Ingress_VPC_Health" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp" 
  cidr_blocks       = [var.vpc_cidr]
  security_group_id = aws_security_group.WebTierSecurityGroup.id
}








# Web tier can send traffic to the internet on Port 443 for the SSM service.
  resource "aws_security_group_rule" "Web_to_SSM_Egress" {
  type                     = "egress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.WebTierSecurityGroup.id
  cidr_blocks              = ["0.0.0.0/0"]
}

# Web tier can send traffic to the internal ALB on port 80 
resource "aws_security_group_rule" "Web_to_InternalALB_Egress" {
  type                     = "egress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = aws_security_group.WebTierSecurityGroup.id
  source_security_group_id = aws_security_group.InternalALBSecurityGroup.id
}




  /*
#For SSH access on the EC2 instances in the web tier 
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Change this to my specific IP
  }


  # This means get absolutely everything out of the web tier to the ALB and the internet.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}*/



# Internal ALB Security Group to only allow traffic from the web tier and allow all traffic outwards.

  resource "aws_security_group" "InternalALBSecurityGroup" {
    name        = "InternalALBSecurityGroup"
  description = "Allow traffic from the web tier to the internal ALB"
  vpc_id      = aws_vpc.ThreeTierWebApp.id
  }



/*
ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    security_groups = [aws_security_group.WebTierSecurityGroup.id]
  }
}
*/


# Allow the Web Tier to talk to the Internal ALB
resource "aws_security_group_rule" "InternalALB_Ingress_From_Web" {
  type                     = "ingress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = aws_security_group.InternalALBSecurityGroup.id
  source_security_group_id = aws_security_group.WebTierSecurityGroup.id
}

# Allow the Internal ALB to talk to the App Tier instances
resource "aws_security_group_rule" "App_Ingress_From_InternalALB" {
  type                     = "ingress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = aws_security_group.AppTierSecurityGroup.id
  source_security_group_id = aws_security_group.InternalALBSecurityGroup.id
}

# Allow the VPC (ALB Health Checks) to "ping" the App Tier
resource "aws_security_group_rule" "App_Ingress_VPC_Health" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = [var.vpc_cidr]
  security_group_id = aws_security_group.AppTierSecurityGroup.id
}

# App tier Security Group to only accept traffic from the internal ALB and allow all traffic outwards.
resource "aws_security_group" "AppTierSecurityGroup" {
  name        = "AppTierSecurityGroup"
  description = "Allow traffic from the internal ALB to the app tier instances"
  vpc_id      = aws_vpc.ThreeTierWebApp.id

}
  

# App tier can send traffic to the database on port 3306 
resource "aws_security_group_rule" "App_to_DB_Egress" {
  type                     = "egress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.AppTierSecurityGroup.id
  source_security_group_id = aws_security_group.DatabaseTierSecurityGroup.id
}

# App tier can send traffic to the internal ALB on port 80 for health checks 
resource "aws_security_group_rule" "InternalALB_to_App_Egress" {
  type                     = "egress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  security_group_id        = aws_security_group.InternalALBSecurityGroup.id
  source_security_group_id = aws_security_group.AppTierSecurityGroup.id
}

# App tier can send traffic to the internet on Port 443 for the SSM service.
resource "aws_security_group_rule" "App_to_SSM_Egress" {
  type                     = "egress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.AppTierSecurityGroup.id
  cidr_blocks              = ["0.0.0.0/0"] 
}


# Allow Web Tier to fetch software updates via HTTP
resource "aws_security_group_rule" "Web_to_Internet_HTTP_Egress" {
  type              = "egress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  security_group_id = aws_security_group.WebTierSecurityGroup.id
  cidr_blocks       = ["0.0.0.0/0"] 
}

# Allow App Tier to fetch software updates via HTTP
resource "aws_security_group_rule" "App_to_Internet_HTTP_Egress" {
  type              = "egress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  security_group_id = aws_security_group.AppTierSecurityGroup.id
  cidr_blocks       = ["0.0.0.0/0"] 
}


# Database tier Security Group to only allow traffic from the App Tier 

resource "aws_security_group" "DatabaseTierSecurityGroup" {
  name        = "DatabaseTierSecurityGroup"
  description = "Allow traffic from the app tier to the database tier instances"
  vpc_id      = aws_vpc.ThreeTierWebApp.id

  tags = {
    Name = "DatabaseTierSecurityGroup"
  }
}

resource "aws_security_group_rule" "DB_Ingress_From_App" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.DatabaseTierSecurityGroup.id
  source_security_group_id = aws_security_group.AppTierSecurityGroup.id
}
