terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
}

# 1. Cerca automaticamente l'ultima immagine ufficiale di Ubuntu 24.04 LTS
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Account ufficiale Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# 2. Firewall: NESSUNA porta SSH aperta, solo porte UDP per il gioco
resource "aws_security_group" "game_server_sg" {
  name        = "valheim-server-sg"
  description = "Allow only game UDP ports and outbound traffic"

  ingress {
    description = "Valheim Game Ports"
    from_port   = 2456
    to_port     = 2457
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project = "Lab-01-GameServer"
  }
}

# 3. Permessi IAM per collegarsi al server senza SSH (AWS Session Manager)
resource "aws_iam_role" "ssm_role" {
  name = "gameserver-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "https://amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "gameserver-ssm-profile"
  role = aws_iam_role.ssm_role.name
}

# 4. Server Virtuale EC2 con installazione automatica di Docker e Valheim
resource "aws_instance" "game_server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.medium" # ~0.045€/ora (2 vCPU, 4GB RAM). Cambia in "t3.micro" se vuoi spendere 0.00€ (Free Tier)
  vpc_security_group_ids = [aws_security_group.game_server_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  # Script che gira al primo avvio del server Linux
  user_data = <<-EOF
              #!/bin/bash
              apt-get update -y
              apt-get install -y docker.io
              systemctl enable --now docker
              docker run -d --name valheim-server --restart unless-stopped \
                -p 2456-2457:2456-2457/udp \
                -v /opt/valheim-data:/config \
                -e SERVER_NAME="ArchitectLabServer" \
                -e WORLD_NAME="LabWorld" \
                -e SERVER_PASS="LabPass2026!" \
                lloesche/valheim-server
              EOF

  tags = {
    Name    = "Valheim-Dedicated-Lab"
    Project = "Lab-01-GameServer"
  }
}

# 5. Stampa a video l'IP pubblico a fine creazione
output "server_public_ip" {
  description = "IP pubblico per connettersi al server di gioco"
  value       = aws_instance.game_server.public_ip
}
