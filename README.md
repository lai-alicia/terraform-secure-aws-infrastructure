# Secure AWS Infrastructure with Terraform

Reusable Terraform for a **secure-by-default AWS baseline** — VPC with
public/private subnets, least-privilege security groups, a private EC2
instance administered only via SSM, scoped IAM roles, and CloudWatch
logs/alarms/dashboard. Project 4 of a four-project AWS/cloud-security
portfolio (Projects 1–3: cloud security automation, AI intrusion
detection, MLOps pipeline).

> **Status: validated locally, NOT deployed.** `terraform fmt`,
> `terraform validate` and 7 static security tests pass. Nothing has
> been applied to any AWS account, and no AWS resources were created
> for this project.

## Architecture

```mermaid
flowchart TB
    Internet((Internet)) -->|"HTTPS 443<br/>allowed CIDRs only"| EntrySG[Entry security group]
    subgraph VPC["VPC 10.0.0.0/16 — ap-southeast-1"]
        subgraph Public["Public subnets x2 AZ (entry tier only)"]
            IGW[Internet gateway]
            NAT[NAT gateway<br/>optional, OFF by default]
        end
        subgraph Private["Private subnets x2 AZ"]
            EC2[EC2 app instance<br/>no public IP, IMDSv2<br/>encrypted gp3, SSM only]
        end
        EntrySG -->|"app port 8080<br/>SG-to-SG only"| EC2
    end
    EC2 --> IAM[IAM role: SSM core +<br/>own log group only]
    EC2 --> CW[CloudWatch logs<br/>CPU + status alarms<br/>dashboard]
    VPC --> Flow[VPC Flow Logs ALL<br/>to CloudWatch]
```

## Security controls (each one is test-asserted)

| Control | Implementation |
|---|---|
| No open ingress | No `0.0.0.0/0` / `::/0` ingress anywhere; no 22/3389/DB ports |
| App tier isolation | EC2 in private subnet, `associate_public_ip_address = false` |
| SG-to-SG only | App port reachable only from the entry security group |
| No SSH | No key pair; administration via SSM Session Manager |
| IMDSv2 | `http_tokens = "required"`, hop limit 1 |
| Encryption | Root EBS volume `encrypted = true` (gp3) |
| Least-privilege IAM | SSM managed policy + log-write to its own log group; no `*` actions |
| Default SG locked | VPC default security group has zero rules |
| Audit trail | VPC Flow Logs (`ALL`) to CloudWatch with scoped IAM role |
| Monitoring | Detailed EC2 monitoring, CPU/status alarms, dashboard |
| Cost guardrails | NAT gateway and SNS email are opt-in (`false` / empty by default) |
| Secure defaults | HTTPS allow-list defaults to a documentation `/32` placeholder |

## Files

| File | Contents |
|---|---|
| `versions.tf` | Terraform/AWS provider pins, region, default tags |
| `variables.tf` | Typed variables with validation + secure defaults |
| `vpc.tf` | VPC, IGW, 2× public + 2× private subnets, route tables, optional NAT, flow logs |
| `security_groups.tf` | Entry SG (443, allow-list) and app SG (SG-to-SG, 443/DNS egress) |
| `iam.tf` | App IAM role, SSM attachment, scoped log policy, instance profile |
| `ec2.tf` | Private EC2, AL2023 AMI lookup, IMDSv2, encrypted disk, hardening user-data |
| `cloudwatch.tf` | Log group, CPU/status alarms, optional SNS, dashboard |
| `outputs.tf` | IDs, private IP, log groups, SSM connect hint |
| `tests/test_infrastructure.py` | 7 static security tests (no AWS, no network) |
| `scripts/validate.sh` | fmt check + init/validate + tests |
| `terraform.tfvars.example` | Example variables (copy, adjust, never commit real tfvars) |

28 resource blocks in total (subnets/associations expand per AZ;
NAT/EIP/SNS are conditional).

## Validate it (no AWS account needed)

```bash
# Terraform >= 1.5, Python 3.10+
bash scripts/validate.sh
# == terraform fmt -check ==
# == terraform init (no backend) + validate ==
# Success! The configuration is valid.
# == static security tests ==
# 7/7 tests passed
```

## Deploying for real (not done here — read first)

1. Add a remote backend (S3 + DynamoDB lock) in `versions.tf`.
2. Copy `terraform.tfvars.example` to `terraform.tfvars`; set
   `allowed_https_cidrs` to your own IP `/32` (or review carefully
   before using `0.0.0.0/0` for a public site).
3. `terraform plan` and review every resource and the cost estimate:
   EC2 + EBS + CloudWatch are billed; NAT (if enabled) is hourly +
   per-GB; flow-log ingestion is per-GB.
4. `terraform apply` only with account-owner approval.
5. Administer the instance with the `ssm_connect_hint` output — there
   is no SSH path by design.
6. `terraform destroy` when finished; verify in the console that
   nothing billable remains.

## Design notes / next steps

- An ALB in the public subnets would attach the entry SG and forward
  to the app port; it is omitted to keep the baseline minimal and
  cheap, and the SG contract already supports it.
- With NAT off, patching/SSM egress needs VPC endpoints (SSM, EC2
  messages, logs) or a scheduled NAT window — a deliberate cost vs.
  convenience trade-off, documented in `variables.tf`.
- Natural extensions: ACM certificate + ALB HTTPS listener, AWS
  Config rules, GuardDuty/Security Hub enrolment, Checkov/tfsec in CI.
