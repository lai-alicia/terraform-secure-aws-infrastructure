#!/usr/bin/env bash
# Local validation only. No AWS credentials, no plan against an account,
# no apply. Safe to run anywhere with Terraform >= 1.5 and Python 3.10+.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== terraform fmt -check =="
terraform fmt -check -diff

echo "== terraform init (no backend) + validate =="
terraform init -backend=false -input=false >/dev/null
terraform validate

echo "== static security tests =="
python3 tests/test_infrastructure.py

echo "OK: format, validation and security tests passed. Nothing deployed."
