# techcake-infra

Terraform infrastructure project for managing AWS resources using Infrastructure as Code (IaC).

## Project Overview

This project demonstrates Terraform fundamentals using AWS, including:

- Remote Terraform state storage in Amazon S3.
- S3 state versioning and encryption.
- Native S3 state locking.
- AWS provider configuration and default tags.
- Monthly AWS Budget with cost notifications.
- Reusable Terraform modules.
- Separate development and staging environments.

## Repository Structure

```text
techcake-infra/
├── bootstrap/
├── environments/
│   ├── dev/
│   └── staging/
├── modules/
│   ├── vpc/
│   ├── security_groups/
│   ├── rds/
│   └── elasticache/
├── evidence/
│   ├── dev-apply-evidence.txt
│   └── staging-plan-evidence.txt
├── .gitignore
└── README.md
```

## Terraform and AWS Configuration

- Terraform version constraint: `>= 1.11.0, < 2.0.0`
- AWS provider: `hashicorp/aws`
- AWS provider version constraint: `~> 6.0`
- AWS region: `ap-south-1` (Mumbai)
- Default resource tag: `Project = techcake`

## Remote State Backend

Terraform state is stored in an Amazon S3 bucket.

| Setting | Value |
|---|---|
| Bucket | `techcake-infra-tfstate-506456084381` |
| Region | `ap-south-1` |
| State key | `dev/terraform.tfstate` |
| Encryption | SSE-S3 |
| Versioning | Enabled |
| Block Public Access | Enabled |
| State locking | Native S3 lockfile |

The backend uses Terraform's native S3 locking feature through:

```hcl
use_lockfile = true
```

No DynamoDB table is required for state locking.

### Bootstrap Process

The S3 backend bucket was created manually before initializing the Terraform remote backend.

This is necessary because Terraform cannot store its initial state in an S3 bucket that it must first create. Once the bucket was available and secured, Terraform was configured to use it as the remote backend.

## AWS Budget

Terraform manages a monthly AWS cost budget with the following configuration:

| Setting | Value |
|---|---|
| Budget name | `techcake-monthly-budget` |
| Budget type | COST |
| Monthly limit | USD 40 |
| Budget period | Monthly |
| Notifications | 50%, 80%, 100% |
| Notification type | Actual cost |

The notification email is supplied through a sensitive Terraform variable and is not committed to GitHub.

## OIDC roles: why plan and apply are separate

GitHub Actions authenticates to AWS with OpenID Connect (OIDC) — no long-lived AWS keys are stored in GitHub. There are two IAM roles, and they are separate on purpose.

| Role | Who can assume it | Permissions |
|---|---|---|
| `GitHubTerraformPlanRole` | Any pull request (plan jobs) | Read-only: describe/list resources, read state, run `terraform plan` |
| `GitHubTerraformApplyRole` | Only pushes to `main`, inside the `aws-apply` GitHub Environment | Write: create/update/delete resources, write state, run `terraform apply` |

Why they are separate:

- **A plan can never change anything.** Pull requests can come from any branch, and a compromised or careless change could run arbitrary commands in the workflow. The plan role is read-only, so even a malicious workflow change in a PR cannot create, modify or delete infrastructure, and cannot write to the Terraform state.
- **Applying is a deliberate, approved act.** The apply role can only be assumed on a push to `main` (i.e. after a PR is merged) and only inside the `aws-apply` environment, which has a required reviewer. Nobody applies from a laptop, and nobody applies by opening a PR — the apply happens only after review and an explicit manual approval.
- **Least privilege, in both directions.** The plan role never holds write permissions it does not need, and the apply role's permissions never appear in pull-request runs, so a plan run cannot leak or abuse them.
- **Apply uses exactly the plan that was reviewed.** The plan job encrypts the plan file and uploads it as an artifact with a manifest (PR number, head commit, tree SHA, workflow run ID). The apply job downloads that exact artifact, verifies the manifest, decrypts it and applies it — it never generates a fresh plan. So what was reviewed is what gets applied, and the approval covers that specific plan, not whatever the code looks like later.

## Task 2: Reusable Terraform Modules

The infrastructure is organized into reusable modules so that common AWS resources can be managed consistently across environments.

### Modules

| Module | Purpose |
|---|---|
| VPC | Creates the VPC, public and private subnets, routing, and S3 endpoint. |
| Security Groups | Controls traffic between load balancer, application, database, and cache tiers. |
| RDS | Configures the database, subnet group, and parameter group. |
| ElastiCache | Configures Redis in private subnets. |

### Development Environment

- CIDR: `10.20.0.0/16`
- Availability Zones: `ap-south-1a` and `ap-south-1b`
- Two public and two private subnets.
- NAT Gateway disabled to reduce costs.
- Multi-AZ database deployment disabled by default.

Development infrastructure was applied successfully. Verification details are stored in `evidence/dev-apply-evidence.txt`.

### Staging Environment

- CIDR: `10.30.0.0/16`
- Two Availability Zones.
- Two public and two private subnets.
- NAT Gateway disabled.
- RDS Multi-AZ enabled.
- Database instance class: `db.t3.micro`.

The staging configuration was validated and planned.

**Plan result:** 23 to add, 0 to change, 0 to destroy.

Staging was not applied. No staging infrastructure was created by this plan.

Plan evidence is stored in `evidence/staging-plan-evidence.txt`.

## Deployment Instructions

### Development

Navigate to the development environment:

```bash
cd environments/dev
```

Initialize Terraform:

```bash
terraform init
```

Format and validate:

```bash
terraform fmt
terraform validate
```

Review the execution plan:

```bash
terraform plan
```

Apply only when deployment is intended:

```bash
terraform apply
```

### Staging

Navigate to the staging environment:

```bash
cd environments/staging
```

Initialize Terraform:

```bash
terraform init
```

Validate the configuration:

```bash
terraform validate
```

Review the staging plan:

```bash
terraform plan -var-file=staging.tfvars
```

Do not apply staging unless deployment is explicitly intended.

## State Locking Verification

State locking was tested using two concurrent CloudShell sessions against the same remote state.

- The first Terraform operation acquired the state lock.
- The second operation attempted to access the same state and received an S3 `PreconditionFailed` error.
- After the first operation completed and released the lock, the second operation could run successfully.

This demonstrated that concurrent Terraform operations are protected by native S3 state locking.

## Evidence

The `evidence/` directory contains:

- `dev-apply-evidence.txt` — development Terraform state verification.
- `staging-plan-evidence.txt` — staging Terraform plan details.

Terraform state files, plan files, and sensitive variable files are excluded from Git.

## Security

The `.gitignore` file excludes:

- Terraform working directories.
- Terraform state files.
- Sensitive `.tfvars` files.
- Terraform plan files.
- Local Terraform override files.

AWS credentials and secrets must never be committed to this repository.

## Drift detection demo

One inbound rule was added by hand in the AWS console to the dev RDS security group techcake-dev-data-sg, sg-0d570ad4ac7b643d5: Custom TCP, port 8080, source 10.20.0.0/16, the dev VPC CIDR, described as Drift demo rule - added in console, not in Terraform. It is not in the Terraform code, so the pipeline terraform plan reports it as drift - the plan shows the extra rule being removed.

---

**Project:** techcake-infra  
**Purpose:** AWS Infrastructure as Code using Terraform
Terraform CI pipeline validation.
