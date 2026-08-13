# AWS Terraform Fundamentals: EC2, S3, and Reusable Modules

A progressive, hands-on walkthrough of core Terraform workflows on AWS — from first install through building a reusable module — covering the fundamentals every AWS Infrastructure-as-Code project builds on.

> ⚠️ **Cost reminder:** every resource created in this project (EC2 instance, S3 bucket) bills while it exists. Always run `terraform destroy` once you're done verifying a step, before moving on or walking away. This project's resources were destroyed after each verification step — see the note at the end of each section.

## What This Covers

1. Installing Terraform and setting up a dedicated AWS IAM user (least-privilege, never root)
2. Configuring the AWS CLI to authenticate Terraform securely
3. Structuring a first Terraform project (`terraform`, `provider` blocks)
4. The core workflow: `init` → `plan` → `apply`
5. Modifying existing infrastructure in-place and observing Terraform's diff
6. Cleanly tearing down infrastructure with `destroy`
7. Adding an S3 bucket resource
8. Refactoring EC2 configuration into a **reusable child module**

## 1. Install Terraform & Set Up a Dedicated IAM User

Terraform was installed following [HashiCorp's official instructions](https://developer.hashicorp.com/terraform/install) for the target OS.

**Security practice:** rather than using AWS root credentials, a dedicated IAM user was created specifically for Terraform to authenticate as — root credentials should never be used for day-to-day operations, since they have unrestricted account access with no ability to scope or revoke individual permissions cleanly.

```
IAM → Users → Create user → attach a scoped policy → Security credentials → Create access key → CLI
```

## 2. Configure the AWS CLI

```bash
aws configure
```
```
AWS Access Key ID [None]: ****************
AWS Secret Access Key [None]: ****************
Default region name [None]: us-east-1
Default output format [None]: json
```

Credentials are stored by the AWS CLI outside the project directory — Terraform reads them automatically, and they are never hardcoded into any `.tf` file or committed to this repo.

Verified the identity Terraform will authenticate as:
```bash
aws sts get-caller-identity
```

## 3. First Terraform Project

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}
```

## 4. Core Workflow: init → plan → apply

```bash
terraform init    # downloads the AWS provider plugin
terraform plan     # previews changes — nothing is created yet
terraform apply    # creates the resources after typing "yes" to confirm
```

`terraform plan` is the safety net in this workflow — it shows exactly what will change *before* anything happens in AWS, so mistakes are caught before they become real infrastructure.

## 5. Modifying Infrastructure In-Place

Changed the EC2 instance's `instance_type` from `t3.micro` to `t3.small` directly in the `.tf` file, then re-ran the workflow:

```bash
terraform plan
```
```
# aws_instance.app_server will be updated in-place
~ resource "aws_instance" "app_server" {
      id
    ~ instance_type = "t3.micro" -> "t3.small"
      tags = {
          "Name" = "terraform-demo-instance"
      }
      # (39 unchanged attributes hidden)
  }

Plan: 0 to add, 1 to change, 0 to destroy.
```

The `~` symbol indicates an in-place modification, distinct from `+` (create) and `-` (destroy) — Terraform determined this change could be applied to the existing instance without needing to destroy and recreate it.

```bash
terraform apply
```

## 6. Destroy Infrastructure Cleanly

```bash
terraform destroy
```

Terraform reads its own state file to determine the correct teardown order automatically — no manual sequencing required, unlike deleting resources one at a time through the AWS Console.

*Resources from this step were destroyed after verification, before continuing to the next section.*

## 7. Adding an S3 Bucket

```hcl
resource "aws_s3_bucket" "demo_bucket" {
  bucket = "your-unique-terraform-demo-bucket" # S3 bucket names are globally unique

  tags = {
    Name        = "Terraform Demo Bucket"
    Environment = "Dev"
  }
}
```

*This bucket was destroyed after verification, per the cost-management practice above.*

## 8. Building a Reusable Terraform Module

The EC2 configuration was refactored out of the root project and into a **child module** — a self-contained, reusable folder that accepts inputs instead of hardcoding values, so the same configuration can be reused for multiple instances with different parameters.

**Project structure:**
```
aws-terraform-fundamentals-ec2-s3/
├── main.tf                 # root: provider config, module call, S3 bucket
├── modules/
│   └── ec2/
│       ├── main.tf          # the reusable aws_instance resource
│       └── variables.tf     # the module's required inputs
└── .gitignore
```

**`main.tf`** (root) — calls the module and supplies its inputs:
```hcl
module "ec2" {
  source        = "./modules/ec2"
  ami           = "ami-0b6d9d3d33ba97d99"
  instance_type = "t3.micro"
  name          = "terraform-demo-instance"
}
```

**`modules/ec2/main.tf`** — the module's resource definition, written generically using variables rather than hardcoded values:
```hcl
resource "aws_instance" "app_server" {
  ami           = var.ami
  instance_type = var.instance_type

  tags = {
    Name = var.name
  }
}
```

**`modules/ec2/variables.tf`** — the module's required inputs (no defaults — this forces the caller to consciously supply every value):
```hcl
variable "ami" {
  description = "AMI ID for the EC2 instance"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "name" {
  description = "Name tag for the EC2 instance"
  type        = string
}
```

Since the module introduces a new file Terraform needs to register, `init` was re-run before planning:
```bash
terraform init
```
```
Initializing modules...
- ec2 in modules/ec2
Initializing provider plugins...
Terraform has been successfully initialized!
```

```bash
terraform plan
```
```
Plan: 1 to add, 0 to change, 0 to destroy.
```

```bash
terraform apply
```

Verified in the EC2 Console: instance running, correct instance type, `3/3` status checks passed.

*Resources were destroyed after verification.*

## Security Notes

- AWS credentials are never hardcoded in any `.tf` file — authentication runs through a dedicated IAM user (not root), configured via the AWS CLI and stored outside the project directory.
- `.gitignore` excludes `terraform.tfstate`, `.terraform/`, and any `*.tfvars`, since state files can contain sensitive resource details and should never be committed to a public repo.
- All resources in this project were destroyed after each verification step to avoid ongoing charges.

## Key Takeaways (Interview-Ready Framing)

> "A Terraform module is a self-contained, reusable folder of resources that accepts inputs rather than hardcoding values — the same pattern as a function in any programming language. I built an EC2 configuration first as a plain resource block, then refactored it into a child module once I understood exactly what it needed to do, so the resource definition itself never hardcodes values like AMI ID or instance type — those come from whatever calls the module."
