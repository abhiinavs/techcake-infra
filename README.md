# techcake-infra

Terraform infrastructure project for managing AWS resources using Infrastructure as Code (IaC).

## Project Overview

This project demonstrates Terraform fundamentals using AWS, including:

- Remote Terraform state storage in Amazon S3.
- S3 state versioning and encryption.
- Native S3 state locking.
- AWS provider configuration and default tags.
- Monthly AWS Budget with cost notifications.

## Repository Structure

```text
techcake-infra/
├── environments/
│   └── dev/
│       ├── backend.tf
│       ├── main.tf
│       ├── provider.tf
│       ├── variables.tf
│       ├── versions.tf
│       └── .terraform.lock.hcl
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

## Deployment Instructions

### 1. Navigate to the development environment

```bash
cd environments/dev
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Configure the notification email

Create a local `terraform.tfvars` file:

```hcl
notification_email = "your-email@example.com"
```

This file is excluded from Git using `.gitignore`.

### 4. Validate the configuration

```bash
terraform fmt
terraform validate
```

### 5. Review the execution plan

```bash
terraform plan
```

### 6. Apply the configuration

```bash
terraform apply
```

Review the proposed changes and confirm when prompted.

## State Locking Verification

State locking was tested using two concurrent CloudShell sessions against the same remote state.

- The first Terraform operation acquired the state lock.
- The second operation attempted to access the same state and received an S3 `PreconditionFailed` error.
- After the first operation completed and released the lock, the second operation could run successfully.

This demonstrated that concurrent Terraform operations are protected by native S3 state locking.

## Security

The `.gitignore` file excludes:

- Terraform working directories.
- Terraform state files.
- Sensitive `.tfvars` files.
- Terraform plan files.
- Local Terraform override files.

AWS credentials and secrets must never be committed to this repository.

---

**Project:** techcake-infra  
**Purpose:** AWS Infrastructure as Code using Terraform
