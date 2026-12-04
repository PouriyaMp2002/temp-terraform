# Project 02 — Network validation lab

A complete, disposable integration-test configuration for the existing platform network. Copy the `tests/` and `docs/` directories from the archive into the repository root (merge directories; do not overwrite existing unrelated docs). No edits to the existing shared network module or the existing environment roots are required for these tests, assuming the previous changes have been applied.

## Layout

- `dev/`: independent dev test root, S3 backend, fault-mode variable.
- `prod/`: independent prod test root, S3 backend, healthy mode only.
- `module/`: shared test implementation (EC2, IAM, S3, SGs, dev-only fault subnet, NACL, route table and startup services).
- `verify.py`: actual AWS routing/SSM integration checks; run from each test root.
- `../../docs/runbooks/network-validation.md`: exact test, fault, restore and destroy commands.
- `../../docs/architecture/project02-network-design.md`: reserved CIDR plan and design decisions.
- `../../docs/evidence/project02-checklist.md`: evidence template; no results are claimed before execution.

## Prerequisites

Terraform >= 1.10, AWS provider 6.x, AWS CLI v2, Python 3, authenticated AWS credentials for the account in the repository's original S3 backend. The test roots use the original bucket and new keys `dev/network-tests/terraform.tfstate` and `prod/network-tests/terraform.tfstate`. The backend bucket must already exist and the credentials must be able to read each environment's network state and read/write/lock the test state. The provider explicitly checks the account. Operator also needs EC2, IAM (including PassRole), S3, SSM Parameter Store, SSM Run Command, and read permissions for CloudWatch Logs/flow logs. Use the same profile/account for Terraform and AWS CLI; never put credentials in the code.

Prerequisite network deployment: dev uses NAT `single`, prod uses `per_az`; both have S3 gateway endpoints, local-only DB route tables and the new `isolated_route_table_ids` root output. The test module reads the deployed state, not the environment's tfvars. Existing flow logs should be ACTIVE and delivering successfully. Dev lab CIDR `10.10.48.0/24` must be free; the uploaded module reserves extra isolated allocations starting at 66, so this CIDR does not overlap its designed subnets. Check for any other allocations in the actual VPC.

## Quick start (Bash, from repository root)

```bash
cd tests/network/dev
terraform init
terraform fmt -check -recursive # optional; run terraform fmt -recursive in tests/network to format all roots/module
terraform validate
terraform plan -out=lab.tfplan
terraform apply lab.tfplan
python3 ../verify.py
```

First-time SSM registration or flow log delivery can take time. If the check reports a missing flow-log delivery status or agent not online, investigate and rerun. No CloudShell, kubectl, SSH key, public instance IP or bastion needed. The test runner uses AWS API calls from your terminal and executes only probe commands via SSM.

Run the detailed runbook for four development fault scenarios and production validation. Do not apply a fault in production. Destroy the test roots when finished. Test costs: five t3.micro instances in total if both environments run concurrently, encrypted EBS, temporary S3 requests/storage, NAT traffic, and CloudWatch logs. Existing NATs/other platform resources continue to incur their own charges even after test cleanup.

## Validation performed on this package

Python syntax and shell syntax checked; HCL reviewed statically. Terraform CLI/provider not available in the authoring runtime, so `terraform fmt`, `terraform validate`, plans and live acceptance tests have not been executed. Treat the first local plan as mandatory. No credentials, state, saved plans or fabricated test results included.
