
# Subnets cannot be directly attatched to the database instances, instead there needs to be a defined subnet group that contains the database subnets we created earier. These bundled together private subnets can then be used by the actual database.
resource "aws_db_subnet_group" "DatabaseSubnetGroup" {
  name       = "three-tier-web-app-db-subnet-group"
  subnet_ids = [aws_subnet.PrivateSubnet3-DatabaseTier.id, aws_subnet.PrivateSubnet4-DatabaseTier.id]

  tags = {
    Name = "ThreeTierWebApp-DatabaseSubnetGroup"
  }
}

resource "aws_db_instance" "DatabaseInstance" {
  identifier              = "threetierwebapp-databaseinstance"
  allocated_storage       = 20
  engine                  = "mysql"
  engine_version          = "8.0"
  instance_class          = "db.t3.micro"
  db_name                 = "threetierwebappdb"
  username                = "admin"
  password                = "Admin1234!"
  parameter_group_name    = "default.mysql8.0"
  # In this case, skip final snapshot means we can delete this database without being forced to make a final snapshot. Great for testing, potentially devastating in production.
  skip_final_snapshot     = true
  # Multi AZ is not available in free tier, so will be disabled for this project.
  multi_az                = false
  publicly_accessible     = false
  vpc_security_group_ids = [aws_security_group.DatabaseTierSecurityGroup.id]
  db_subnet_group_name   = aws_db_subnet_group.DatabaseSubnetGroup.name

  tags = {
    Name = "ThreeTierWebApp-DatabaseInstance"
  }
}
