# Terraform Configuration

This directory contains Terraform configurations for provisioning
ExpoScholar infrastructure via infrastructure as code.

## File Inventory

- `main.tf`: Core resource definitions (VPC, subnets, compute, storage)
- `variables.tf`: Input variables with type hints and descriptions
- `outputs.tf`: Output values (IDs, endpoints, credentials)
- `providers.tf`: AWS provider configuration and required versions
- `terraform.tfvars` (ignored): Environment-specific variables

## Usage

```bash
# Initialize working directory
terraform init

# Review changes
terraform plan

# Apply changes
terraform apply

# Destroy resources
terraform destroy
```

## Components

- VPC with public/private subnets
- Security groups and network ACLs
- RDS (PostgreSQL) and optional Redis
- EC2 instances and/or ECS services
- Application Load Balancer
- S3 buckets for media/static assets
- CloudFront distribution for CDN

## Environment Variables

```bash
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_DEFAULT_REGION=us-west-2
```

Use a remote backend (e.g., S3 + DynamoDB) for state locking in shared
environments.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file in
the project root for full details.
