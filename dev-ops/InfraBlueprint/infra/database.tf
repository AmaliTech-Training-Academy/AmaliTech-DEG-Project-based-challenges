# Use both private subnets so RDS has a subnet in each AZ.
resource "aws_db_subnet_group" "main" {
  name       = "vela-payments-db-subnets"
  subnet_ids = aws_subnet.private[*].id
}

# Put the db security group in the same VPC as the EC2.
resource "aws_security_group" "db" {
  name        = "db-sg"
  description = "Allow PostgreSQL connections from the web security group"
  vpc_id      = aws_vpc.main.id
}


resource "aws_vpc_security_group_ingress_rule" "db_postgres" {
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.web.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

resource "aws_db_instance" "main" {
  identifier        = "vela-payments-db"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"
  allocated_storage = 20

  # Credentials
  username = var.db_username
  password = var.db_password

  # Use the private subnet group
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false

  # Encrypt the database volume.
  storage_encrypted   = true
  skip_final_snapshot = true
}