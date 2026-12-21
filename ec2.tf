# ---------------------------------------------------------------------------
# App instance: PRIVATE subnet, no public IP, IMDSv2 required,
# encrypted root volume, detailed monitoring, SSM-managed (no key pair).
# ---------------------------------------------------------------------------

data "aws_ami" "amazon_linux_2023" {
  count       = var.ami_id == "" ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "app" {
  ami                         = var.ami_id != "" ? var.ami_id : data.aws_ami.amazon_linux_2023[0].id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private[0].id
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  associate_public_ip_address = false
  monitoring                  = true
  ebs_optimized               = true

  # No key_name: there is deliberately no SSH key pair. Admin via SSM.

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 20
    encrypted             = true
    delete_on_termination = true
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    # Minimal hardening + a placeholder app on the app port.
    dnf update -y --security || true
    cat > /usr/local/bin/app.py <<'PY'
    from http.server import BaseHTTPRequestHandler, HTTPServer
    class H(BaseHTTPRequestHandler):
        def do_GET(self):
            self.send_response(200); self.end_headers()
            self.wfile.write(b"secure-infra app: ok\n")
        def log_message(self, *a): pass
    HTTPServer(("0.0.0.0", ${var.app_port}), H).serve_forever()
    PY
    nohup python3 /usr/local/bin/app.py >/var/log/app.log 2>&1 &
  EOF

  tags = { Name = "${local.name_prefix}-app" }

  lifecycle {
    # AMI refreshes should be a deliberate, reviewed change.
    ignore_changes = [ami]
  }
}
