#!/usr/bin/env python3
"""Static security tests for the Terraform code. No AWS, no network.

Run: python3 tests/test_infrastructure.py
Each test asserts a security property of the .tf source so a future edit
that weakens the posture (open SSH, public IP, IMDSv1, unencrypted disk)
fails loudly in CI before anyone runs apply.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TF = {p.name: p.read_text() for p in ROOT.glob("*.tf")}
ALL = "\n".join(TF.values())


def ingress_blocks(text):
    return re.findall(r"ingress\s*\{(.*?)\n  \}", text, re.S)


def test_no_open_admin_or_app_ingress():
    for name, text in TF.items():
        for block in ingress_blocks(text):
            assert "0.0.0.0/0" not in block, f"{name}: open ingress {block}"
            assert "::/0" not in block, f"{name}: open IPv6 ingress"
            for port in (22, 3389, 3306, 5432, 6379, 27017):
                assert not re.search(rf"from_port\s*=\s*{port}\b", block), \
                    f"{name}: admin/db port {port} in ingress"


def test_app_ingress_is_sg_to_sg_only():
    sg = TF["security_groups.tf"]
    assert "security_groups = [aws_security_group.entry.id]" in sg
    app = sg.split('resource "aws_security_group" "app"')[1]
    for block in ingress_blocks(app):
        assert "cidr_blocks" not in block, "app ingress must not use CIDRs"


def test_ec2_private_imdsv2_encrypted_no_key():
    ec2 = TF["ec2.tf"]
    assert "associate_public_ip_address = false" in ec2
    assert "aws_subnet.private[0].id" in ec2
    assert 'http_tokens                 = "required"' in ec2  # IMDSv2
    assert "encrypted             = true" in ec2
    assert "key_name" not in ec2.replace("# No key_name", "")
    assert "monitoring                  = true" in ec2


def test_network_shape():
    vpc = TF["vpc.tf"]
    assert vpc.count("map_public_ip_on_launch = false") == 2
    assert "aws_default_security_group" in vpc
    assert 'traffic_type         = "ALL"' in vpc  # flow logs, all traffic
    assert "enable_nat_gateway ? 1 : 0" in vpc     # NAT opt-in (cost guard)


def test_iam_least_privilege():
    iam = TF["iam.tf"]
    assert "AmazonSSMManagedInstanceCore" in iam
    assert "AdministratorAccess" not in ALL
    assert 'Action = "*"' not in ALL and '"*"' not in iam
    # log write scoped to the app's own log group
    assert "aws_cloudwatch_log_group.app.arn" in iam


def test_cloudwatch_alarms_and_retention():
    cw = TF["cloudwatch.tf"]
    assert cw.count("aws_cloudwatch_metric_alarm") == 2
    assert "retention_in_days = var.log_retention_days" in cw
    assert "aws_cloudwatch_dashboard" in cw


def test_secure_defaults():
    variables = TF["variables.tf"]
    assert '"203.0.113.10/32"' in variables       # placeholder, not open
    assert re.search(r'enable_nat_gateway.*?default\s*=\s*false', variables, re.S)
    assert '"ap-southeast-1"' in variables


if __name__ == "__main__":
    tests = [(n, f) for n, f in sorted(globals().items()) if n.startswith("test_")]
    failed = 0
    for name, fn in tests:
        try:
            fn()
            print(f"PASS {name}")
        except AssertionError as e:
            failed += 1
            print(f"FAIL {name}: {e}")
    print(f"{len(tests) - failed}/{len(tests)} tests passed")
    sys.exit(1 if failed else 0)
