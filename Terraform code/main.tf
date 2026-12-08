terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-central-1"
}


resource "aws_vpc" "case-study-3" {
  cidr_block           = "192.168.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "CS3-VPC"
  }
}


resource "aws_subnet" "public_a" {
  vpc_id            = aws_vpc.case-study-3.id
  cidr_block        = "192.168.10.0/24"
  availability_zone = "eu-central-1a"

  tags = {
    Name = "CS3-Public_A"
  }
}

resource "aws_subnet" "private_application_a" {
  vpc_id            = aws_vpc.case-study-3.id
  cidr_block        = "192.168.20.0/24"
  availability_zone = "eu-central-1a"

  tags = {
    Name = "CS3-Private-Application-A"
  }
}

resource "aws_subnet" "private_employee_a" {
  vpc_id            = aws_vpc.case-study-3.id
  cidr_block        = "192.168.30.0/24"
  availability_zone = "eu-central-1a"

  tags = {
    Name = "CS3-Private-Employee-A"
  }
}


resource "aws_subnet" "private_database_b" {
  vpc_id            = aws_vpc.case-study-3.id
  cidr_block        = "192.168.60.0/24"
  availability_zone = "eu-central-1b"

  tags = {
    Name = "CS3-Private-Database-B"
  }
}

resource "aws_subnet" "private_database_a" {
  vpc_id            = aws_vpc.case-study-3.id
  cidr_block        = "192.168.50.0/24"
  availability_zone = "eu-central-1a"

  tags = {
    Name = "CS3-Private-Database-A"
  }
}


resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-IGW"
  }
}


resource "aws_eip" "nat_a" {
  domain = "vpc"

  tags = {
    Name = "CS3-NAT-EIP-A"
  }
}


resource "aws_nat_gateway" "nat_a" {
  allocation_id = aws_eip.nat_a.id
  subnet_id     = aws_subnet.public_a.id

  depends_on = [aws_internet_gateway.igw]

  tags = {
    Name = "CS3-NAT-A"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.case-study-3.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "CS3-Public-RT"
  }
}


resource "aws_route_table" "private_a" {
  vpc_id = aws_vpc.case-study-3.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_a.id
  }

  tags = {
    Name = "CS3-Private-RT-A"
  }
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-Database-RT"
  }
}


resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}



resource "aws_route_table_association" "private_application_a" {
  subnet_id      = aws_subnet.private_application_a.id
  route_table_id = aws_route_table.private_a.id
}

resource "aws_route_table_association" "private_employee_a" {
  subnet_id      = aws_subnet.private_employee_a.id
  route_table_id = aws_route_table.private_a.id
}

resource "aws_route_table_association" "private_database_a" {
  subnet_id      = aws_subnet.private_database_a.id
  route_table_id = aws_route_table.database.id
}

resource "aws_route_table_association" "private_database_b" {
  subnet_id      = aws_subnet.private_database_b.id
  route_table_id = aws_route_table.database.id
}

resource "aws_route_table_association" "private_storage_a" {
  subnet_id      = aws_subnet.private_storage_a.id
  route_table_id = aws_route_table.private_a.id
}


resource "aws_security_group" "reverse_proxy" {
  name        = "CS3-Reverse-Proxy-SG"
  description = "Security group for the NGINX reverse proxy"
  vpc_id      = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-Reverse-Proxy-SG"
  }
}

resource "aws_security_group" "k3s" {
  name        = "CS3-K3s-SG"
  description = "Security group for K3s"
  vpc_id      = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-K3s-SG"
  }
}

resource "aws_security_group" "employee" {
  name        = "CS3-Employee-SG"
  description = "Security group for employee desktops"
  vpc_id      = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-Employee-SG"
  }
}

resource "aws_security_group" "rds" {
  name        = "CS3-RDS-SG"
  description = "Security group for RDS MySQL"
  vpc_id      = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-RDS-SG"
  }
}

resource "aws_security_group" "fileserver" {
  name        = "CS3-Fileserver-SG"
  description = "Security group for the Samba fileserver"
  vpc_id      = aws_vpc.case-study-3.id

  tags = {
    Name = "CS3-Fileserver-SG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "fileserver_from_employee" {
  security_group_id            = aws_security_group.fileserver.id
  referenced_security_group_id = aws_security_group.employee.id
  from_port                    = 445
  to_port                      = 445
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "employee_to_fileserver" {
  security_group_id            = aws_security_group.employee.id
  referenced_security_group_id = aws_security_group.fileserver.id
  from_port                    = 445
  to_port                      = 445
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "fileserver_http" {
  security_group_id = aws_security_group.fileserver.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "fileserver_https" {
  security_group_id = aws_security_group.fileserver.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_k3s" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = aws_security_group.k3s.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}


resource "aws_vpc_security_group_ingress_rule" "reverse_proxy_https" {
  security_group_id = aws_security_group.reverse_proxy.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}


resource "aws_vpc_security_group_ingress_rule" "k3s_from_reverse_proxy" {
  security_group_id            = aws_security_group.k3s.id
  referenced_security_group_id = aws_security_group.reverse_proxy.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "reverse_proxy_to_k3s" {
  security_group_id            = aws_security_group.reverse_proxy.id
  referenced_security_group_id = aws_security_group.k3s.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "reverse_proxy_http" {
  security_group_id = aws_security_group.reverse_proxy.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "reverse_proxy_https" {
  security_group_id = aws_security_group.reverse_proxy.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}


resource "aws_vpc_security_group_egress_rule" "k3s_to_employee" {
  security_group_id            = aws_security_group.k3s.id
  referenced_security_group_id = aws_security_group.employee.id
  from_port                    = 3389
  to_port                      = 3389
  ip_protocol                  = "tcp"
}


resource "aws_vpc_security_group_egress_rule" "k3s_to_rds" {
  security_group_id            = aws_security_group.k3s.id
  referenced_security_group_id = aws_security_group.rds.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}


resource "aws_vpc_security_group_egress_rule" "k3s_http" {
  security_group_id = aws_security_group.k3s.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}


resource "aws_vpc_security_group_egress_rule" "k3s_https" {
  security_group_id = aws_security_group.k3s.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "employee_from_k3s" {
  security_group_id            = aws_security_group.employee.id
  referenced_security_group_id = aws_security_group.k3s.id
  from_port                    = 3389
  to_port                      = 3389
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "employee_http" {
  security_group_id = aws_security_group.employee.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "employee_https" {
  security_group_id = aws_security_group.employee.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_iam_role" "employee" {
  name = "CS3-Employee-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "employee_ssm" {
  role       = aws_iam_role.employee.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}


resource "aws_iam_instance_profile" "employee" {
  name = "CS3-Employee-Profile"
  role = aws_iam_role.employee.name
}

resource "aws_iam_role" "backend" {
  name = "CS3-Backend-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}


resource "aws_iam_role_policy" "backend" {
  name = "CS3-Backend-Policy"
  role = aws_iam_role.backend.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceStatus"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = "ec2:TerminateInstances"
        Resource = "arn:aws:ec2:eu-central-1:*:instance/*"

        Condition = {
          StringEquals = {
            "ec2:ResourceTag/Project" = "CS3"
            "ec2:ResourceTag/Type"    = "Employee"
          }
        }
      },
      {
        Effect = "Allow"
        Action = "ec2:RunInstances"
        Resource = [
          "arn:aws:ec2:eu-central-1:*:image/*",
          aws_subnet.private_employee_a.arn,
          aws_security_group.employee.arn,
          "arn:aws:ec2:eu-central-1:*:volume/*",
          "arn:aws:ec2:eu-central-1:*:network-interface/*",
          aws_launch_template.employee.arn
        ]
      },
      {
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:eu-central-1:*:instance/*"

        Condition = {
          StringEquals = {
            "aws:RequestTag/Project" = "CS3"
            "aws:RequestTag/Type"    = "Employee"
          }
          ArnEquals = {
            "ec2:LaunchTemplate" = aws_launch_template.employee.arn
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = "ec2:CreateTags"
        Resource = "arn:aws:ec2:eu-central-1:*:instance/*"

        Condition = {
          StringEquals = {
            "ec2:CreateAction" = "RunInstances"
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.employee.arn

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ec2.amazonaws.com"
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "ssm:GetCommandInvocation",
          "ssm:DescribeInstanceInformation"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = "ssm:SendCommand"
        Resource = "arn:aws:ssm:eu-central-1::document/AWS-RunPowerShellScript"
      },
      {
        Effect   = "Allow"
        Action   = "ssm:SendCommand"
        Resource = "arn:aws:ec2:eu-central-1:*:instance/*"

        Condition = {
          StringEquals = {
            "ssm:resourceTag/Project" = "CS3"
            "ssm:resourceTag/Type"    = "Employee"
          }
        }
      }

    ]
  })
}

resource "aws_iam_instance_profile" "backend" {
  name = "CS3-Backend-Profile"
  role = aws_iam_role.backend.name
}

resource "aws_iam_role" "monitoring" {
  name = "CS3-Monitoring-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy" "monitoring" {
  name = "CS3-Monitoring-Policy"
  role = aws_iam_role.monitoring.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:GetMetricData",
          "cloudwatch:ListMetrics",
          "ec2:DescribeInstances",
          "ec2:DescribeRegions",
          "ec2:DescribeTags",
          "rds:DescribeDBInstances",
          "ce:GetCostAndUsage"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role" "k3s" {
  name = "CS3-K3s-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy" "k3s_ecr" {
  name = "CS3-K3s-ECR-Policy"
  role = aws_iam_role.k3s.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        Resource =[
          aws_ecr_repository.backend.arn,
          aws_ecr_repository.frontend.arn
        ]
      }
    ]
  })
}

resource "aws_iam_role" "reverse_proxy" {
  name = "CS3-Reverse-Proxy-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "reverse_proxy_ssm" {
  role       = aws_iam_role.reverse_proxy.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "reverse_proxy" {
  name = "CS3-Reverse-Proxy-Profile"
  role = aws_iam_role.reverse_proxy.name
}

resource "aws_iam_role_policy_attachment" "k3s_ssm" {
  role       = aws_iam_role.k3s.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "k3s" {
  name = "CS3-K3s-Profile"
  role = aws_iam_role.k3s.name
}

resource "aws_iam_role" "fileserver" {
  name = "CS3-Fileserver-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "fileserver_ssm" {
  role       = aws_iam_role.fileserver.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "fileserver" {
  name = "CS3-Fileserver-Profile"
  role = aws_iam_role.fileserver.name
}

data "aws_ami" "windows" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2022-English-Full-Base-*"]
  }
}

resource "aws_launch_template" "employee" {
  name_prefix   = "CS3-Employee-"
  image_id      = data.aws_ami.windows.id
  instance_type = "t3.medium"

  iam_instance_profile {
    name = aws_iam_instance_profile.employee.name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.employee.id]
  }
  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = 50
      volume_type           = "gp2"
      encrypted             = true
      delete_on_termination = true
    }
  }
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  tag_specifications {
    resource_type = "instance"

    tags = {
      Project = "CS3"
      Type    = "Employee"
    }
  }
}

data "aws_ami" "ubuntu" {
  owners = ["099720109477"]

  filter {
    name   = "image-id"
    values = ["ami-02b235f0c6ba82ba2"]
  }
}

resource "aws_instance" "k3s" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.xlarge"
  subnet_id                   = aws_subnet.private_application_a.id
  vpc_security_group_ids      = [aws_security_group.k3s.id]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.k3s.name

  root_block_device {
    volume_size           = 50
    volume_type           = "gp2"
    encrypted             = true
    delete_on_termination = true
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = {
    Name    = "CS3-K3s"
    Project = "CS3"
    Type    = "Application"
  }

  user_data = <<-EOF
  #!/bin/bash
  set -eo pipefail
  apt-get update
  apt-get install -y curl
  curl -sfL https://get.k3s.io | sh -
EOF
}

resource "aws_instance" "reverse_proxy" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public_a.id
  vpc_security_group_ids      = [aws_security_group.reverse_proxy.id]
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.reverse_proxy.name

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name    = "CS3-Reverse-Proxy"
    Project = "CS3"
    Type    = "Reverse-Proxy"
  }

  depends_on = [
    aws_route_table_association.public_a,
    aws_iam_role_policy_attachment.reverse_proxy_ssm
  ]

  user_data = <<-EOF
    #!/bin/bash
    set -e
    apt-get update
    apt-get install -y nginx
    systemctl enable --now nginx
  EOF
}

resource "aws_eip" "reverse_proxy" {
  domain   = "vpc"
  instance = aws_instance.reverse_proxy.id

  tags = {
    Name = "CS3-Reverse-Proxy-EIP"
  }
}

resource "aws_instance" "fileserver" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.private_storage_a.id
  vpc_security_group_ids      = [aws_security_group.fileserver.id]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.fileserver.name

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name    = "CS3-Fileserver"
    Project = "CS3"
    Type    = "Storage"
  }

  depends_on = [
    aws_route_table_association.private_storage_a,
    aws_iam_role_policy_attachment.fileserver_ssm
  ]

  user_data = <<-EOF
    #!/bin/bash
    set -e
    apt-get update
    apt-get install -y samba
    systemctl enable --now smbd
  EOF
}

resource "aws_ebs_volume" "fileserver_data" {
  availability_zone = "eu-central-1a"
  size              = 50
  type              = "gp2"
  encrypted         = true

  tags = {
    Name    = "CS3-Fileserver-Data"
    Project = "CS3"
  }
}

resource "aws_volume_attachment" "fileserver_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.fileserver_data.id
  instance_id = aws_instance.fileserver.id
}

resource "aws_db_subnet_group" "rds" {
  name = "cs3-db-subnet-group"

  subnet_ids = [
    aws_subnet.private_database_a.id,
    aws_subnet.private_database_b.id
  ]

  tags = {
    Name    = "CS3-DB-Subnet-Group"
    Project = "CS3"
  }
}

resource "aws_db_instance" "rds" {
  identifier     = "cs3-database"
  engine         = "mysql"
  instance_class = "db.t3.medium"

  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp2"
  storage_encrypted     = true

  multi_az                = false
  availability_zone       = "eu-central-1a"
  publicly_accessible     = false
  backup_retention_period = 7
  deletion_protection     = false
  skip_final_snapshot     = true

  db_name  = "hrportal"
  username = "dbadmin"

  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.rds.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  tags = {
    Name    = "CS3-RDS"
    Project = "CS3"
    Type    = "Database"
  }
}

resource "aws_subnet" "private_storage_a" {
  vpc_id            = aws_vpc.case-study-3.id
  cidr_block        = "192.168.40.0/24"
  availability_zone = "eu-central-1a"

  tags = {
    Name    = "CS3-Private-Storage-A"
    Project = "CS3"
  }
}

resource "aws_ecr_repository" "backend" {
  name                 = "cs3-backend"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name    = "CS3-Backend-ECR"
    Project = "CS3"
  }
}

resource "aws_ecr_repository" "frontend" {
  name                 = "cs3-frontend"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name    = "CS3-Frontend-ECR"
    Project = "CS3"
  }
}
