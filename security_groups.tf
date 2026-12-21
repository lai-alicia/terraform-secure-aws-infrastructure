# ---------------------------------------------------------------------------
# Security groups, least-privilege by construction:
#  - entry SG: HTTPS only, only from var.allowed_https_cidrs
#    (placeholder /32 by default -> nothing real can connect).
#  - app SG:   app port only FROM the entry SG (SG-to-SG reference,
#    no CIDR ingress at all). No SSH, no RDP, ever: administration is
#    via SSM Session Manager through the IAM instance role.
#  - egress:   HTTPS (443) only, for OS/package updates and AWS APIs.
# ---------------------------------------------------------------------------

resource "aws_security_group" "entry" {
  name        = "${local.name_prefix}-entry-sg"
  description = "Public HTTPS entry point (ALB). Restricted CIDRs only."
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTPS from allowed CIDRs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.allowed_https_cidrs
  }

  egress {
    description = "To app tier on app port within VPC"
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = { Name = "${local.name_prefix}-entry-sg" }
}

resource "aws_security_group" "app" {
  name        = "${local.name_prefix}-app-sg"
  description = "Private app instance. Ingress only from entry SG."
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "App port from entry security group only"
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.entry.id]
  }

  egress {
    description = "HTTPS out for updates and AWS APIs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS to VPC resolver"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["${cidrhost(var.vpc_cidr, 2)}/32"] # VPC resolver (.2)
  }

  tags = { Name = "${local.name_prefix}-app-sg" }
}
