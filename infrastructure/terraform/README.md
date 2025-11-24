# Terraform Infrastructure as Code

This directory contains Terraform configurations for provisioning ExpoScholar
infrastructure on AWS. These configurations enable version-controlled,
reproducible infrastructure deployment with support for multiple environments
(development, staging, production).

## Overview

The Terraform configuration provisions a complete AWS infrastructure stack for
ExpoScholar, including:

- **Networking**: VPC with public and private subnets across multiple
  availability zones, internet gateway, NAT gateways, and route tables.

- **Compute**: EC2 instances or ECS clusters for running ExpoScholar
  applications, with auto-scaling groups and load balancers.

- **Database**: RDS PostgreSQL instance with multi-AZ deployment for high
  availability, automated backups, and point-in-time recovery.

- **Caching**: ElastiCache Redis cluster for session storage and application
  caching.

- **Storage**: S3 buckets for media files, static assets, backups, and
  Terraform state.

- **Content Delivery**: CloudFront distribution for global content delivery
  and DDoS protection.

- **Security**: Security groups, network ACLs, IAM roles, and policies for
  secure access control.

## File Inventory

- `main.tf`: Core resource definitions including VPC, subnets, compute
  instances, RDS, ElastiCache, S3 buckets, CloudFront, and security groups.
  This is the primary file containing infrastructure definitions.

- `variables.tf`: Input variable definitions with type hints, descriptions, and
  default values. Variables allow customization without modifying core
  configuration.

- `outputs.tf`: Output values that expose important resource information (VPC
  IDs, database endpoints, load balancer DNS names, etc.) for use by other
  configurations or external systems.

- `providers.tf`: Provider configuration specifying AWS provider version
  requirements and authentication settings.

- `terraform.tfvars` (git-ignored): Environment-specific variable values. Create
  separate `.tfvars` files for each environment (e.g., `dev.tfvars`,
  `prod.tfvars`).

## Prerequisites

### Required Tools

1. **Terraform**: Version 1.0+ installed
   ```bash
   # Verify installation
   terraform version
   ```

2. **AWS CLI**: Configured with appropriate credentials
   ```bash
   # Verify configuration
   aws sts get-caller-identity
   ```

3. **Git**: For version control of infrastructure code

### AWS Account Setup

1. **AWS Account**: Active AWS account with appropriate service quotas

2. **IAM User/Role**: User or role with permissions to create:
   - VPC and networking resources
   - EC2 instances and ECS clusters
   - RDS databases
   - ElastiCache clusters
   - S3 buckets
   - CloudFront distributions
   - IAM roles and policies
   - Security groups and network ACLs

3. **AWS Credentials**: Configured via one of:
   - Environment variables: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`
   - AWS credentials file: `~/.aws/credentials`
   - IAM role (when running on EC2)
   - AWS SSO

4. **Default Region**: Set `AWS_DEFAULT_REGION` environment variable or
   configure in provider block

## Quick Start

### Initial Setup

1. **Navigate to terraform directory**:
   ```bash
   cd infrastructure/terraform
   ```

2. **Initialize Terraform**:
   ```bash
   terraform init
   ```
   This downloads required providers and modules.

3. **Review variables**:
   ```bash
   # View available variables
   terraform variables
   ```

4. **Create terraform.tfvars** (git-ignored):
   ```hcl
   # Example terraform.tfvars
   environment = "development"
   region      = "us-west-2"
   vpc_cidr    = "10.0.0.0/16"
   
   # Database
   db_instance_class = "db.t3.micro"
   db_allocated_storage = 20
   
   # Compute
   instance_type = "t3.medium"
   min_size      = 1
   max_size      = 3
   ```

5. **Review execution plan**:
   ```bash
   terraform plan
   ```

6. **Apply infrastructure**:
   ```bash
   terraform apply
   ```

### Remote State Configuration (Recommended)

For shared environments or team collaboration, configure remote state with
S3 backend and DynamoDB locking:

1. **Create S3 bucket and DynamoDB table** (one-time setup):
   ```bash
   aws s3 mb s3://exposcholar-terraform-state
   aws dynamodb create-table \
     --table-name terraform-state-lock \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --billing-mode PAY_PER_REQUEST
   ```

2. **Configure backend in providers.tf**:
   ```hcl
   terraform {
     backend "s3" {
       bucket         = "exposcholar-terraform-state"
       key            = "infrastructure/terraform.tfstate"
       region         = "us-west-2"
       dynamodb_table = "terraform-state-lock"
       encrypt        = true
     }
   }
   ```

3. **Reinitialize**:
   ```bash
   terraform init -migrate-state
   ```

## Infrastructure Components

### Networking

**VPC**: Virtual Private Cloud with configurable CIDR block

**Subnets**:
- **Public subnets**: Internet-facing subnets for load balancers and NAT
  gateways (one per availability zone)
- **Private subnets**: Internal subnets for application instances and
  databases (one per availability zone)

**Internet Gateway**: Provides internet access for public subnets

**NAT Gateways**: Enables outbound internet access for private subnets (one per
availability zone for high availability)

**Route Tables**: Separate route tables for public and private subnets

**Security Groups**: Network-level firewall rules:
- **ALB security group**: Allows HTTP/HTTPS from internet
- **Application security group**: Allows traffic from ALB only
- **Database security group**: Allows traffic from application security group
  only
- **Redis security group**: Allows traffic from application security group only

### Compute

**EC2 Instances or ECS Cluster**: Configurable compute option:
- **EC2**: Direct EC2 instances with auto-scaling groups
- **ECS**: Container-based deployment on ECS Fargate or EC2

**Auto Scaling Group**: Automatically scales instances based on load

**Application Load Balancer (ALB)**: Distributes traffic across instances,
provides SSL termination, and health checks

### Database

**RDS PostgreSQL**: Managed PostgreSQL database with:
- Multi-AZ deployment for high availability
- Automated backups with configurable retention
- Point-in-time recovery
- Encryption at rest
- Parameter groups for optimization

**Database Subnet Group**: Isolates database in private subnets

### Caching

**ElastiCache Redis**: Managed Redis cluster for:
- Session storage
- Application caching
- Rate limiting counters

**Redis Subnet Group**: Isolates Redis in private subnets

### Storage

**S3 Buckets**:
- **Media bucket**: User-uploaded images and videos
- **Static bucket**: Static assets (CSS, JavaScript, images)
- **Backup bucket**: Automated backups from CronJobs
- **Terraform state bucket**: Remote state storage (if configured)

**Bucket Policies**: Restrict access to appropriate services only

**Lifecycle Policies**: Automatically transition objects to cheaper storage
classes and delete old objects

### Content Delivery

**CloudFront Distribution**: Global CDN for:
- Static asset delivery
- Media file streaming
- DDoS protection
- SSL/TLS termination

**Origins**: S3 buckets and ALB as CloudFront origins

### Security

**IAM Roles**: Service roles for EC2, ECS, RDS, and other services

**IAM Policies**: Least-privilege policies for each role

**Security Groups**: Network-level access control

**Network ACLs**: Additional subnet-level access control (optional)

## Configuration Variables

### Required Variables

- `environment`: Environment name (development, staging, production)
- `region`: AWS region for resource deployment
- `vpc_cidr`: CIDR block for VPC (e.g., "10.0.0.0/16")

### Optional Variables

**Database**:
- `db_instance_class`: RDS instance type (default: "db.t3.micro")
- `db_allocated_storage`: Initial storage in GB (default: 20)
- `db_multi_az`: Enable multi-AZ deployment (default: false)
- `db_backup_retention`: Backup retention in days (default: 7)

**Compute**:
- `instance_type`: EC2 instance type (default: "t3.medium")
- `min_size`: Minimum instances in auto-scaling group (default: 1)
- `max_size`: Maximum instances in auto-scaling group (default: 3)
- `desired_capacity`: Desired instances (default: 2)

**Networking**:
- `availability_zones`: List of availability zones (default: auto-detected)
- `public_subnet_cidrs`: CIDR blocks for public subnets
- `private_subnet_cidrs`: CIDR blocks for private subnets

**Tags**:
- `project_name`: Project name for resource tagging
- `additional_tags`: Map of additional tags to apply to all resources

## Usage Examples

### Development Environment

```bash
# Create dev.tfvars
cat > dev.tfvars <<EOF
environment = "development"
region      = "us-west-2"
vpc_cidr    = "10.0.0.0/16"

db_instance_class = "db.t3.micro"
instance_type     = "t3.small"
min_size          = 1
max_size          = 2
EOF

# Plan and apply
terraform plan -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
```

### Production Environment

```bash
# Create prod.tfvars
cat > prod.tfvars <<EOF
environment = "production"
region      = "us-west-2"
vpc_cidr    = "10.0.0.0/16"

db_instance_class    = "db.r5.large"
db_multi_az          = true
db_backup_retention  = 30
instance_type        = "t3.large"
min_size             = 3
max_size             = 10
EOF

# Plan and apply with confirmation
terraform plan -var-file=prod.tfvars
terraform apply -var-file=prod.tfvars
```

### Targeted Operations

```bash
# Create only networking resources
terraform apply -target=aws_vpc.main -target=aws_subnet.public

# Destroy specific resource
terraform destroy -target=aws_instance.app

# Refresh state without changes
terraform refresh
```

## Outputs

After applying, Terraform outputs important resource information:

```bash
# View all outputs
terraform output

# View specific output
terraform output vpc_id
terraform output database_endpoint
terraform output alb_dns_name
```

Common outputs include:
- `vpc_id`: VPC identifier
- `public_subnet_ids`: Public subnet IDs
- `private_subnet_ids`: Private subnet IDs
- `database_endpoint`: RDS endpoint address
- `redis_endpoint`: ElastiCache endpoint address
- `alb_dns_name`: Application Load Balancer DNS name
- `s3_media_bucket`: Media S3 bucket name
- `cloudfront_distribution_id`: CloudFront distribution ID

## State Management

### Viewing State

```bash
# Show current state
terraform show

# List resources in state
terraform state list

# Show specific resource
terraform state show aws_vpc.main
```

### State Manipulation

```bash
# Import existing resource
terraform import aws_vpc.main vpc-12345678

# Remove resource from state (does not destroy)
terraform state rm aws_instance.app

# Move resource in state
terraform state mv aws_instance.old aws_instance.new
```

### State Locking

When using remote state with DynamoDB:
- Terraform automatically locks state during operations
- Prevents concurrent modifications
- Lock is released after operation completes
- Manual unlock if needed: `terraform force-unlock <lock-id>`

## Operational Procedures

### Updating Infrastructure

1. **Modify configuration**: Edit `.tf` files as needed

2. **Review changes**:
   ```bash
   terraform plan
   ```

3. **Apply changes**:
   ```bash
   terraform apply
   ```

4. **Verify changes**: Check AWS console or use outputs to verify resources

### Destroying Infrastructure

**Warning**: This permanently deletes all resources!

```bash
# Review what will be destroyed
terraform plan -destroy

# Destroy infrastructure
terraform destroy

# Destroy with variable file
terraform destroy -var-file=prod.tfvars
```

**Important**: Some resources (S3 buckets with versioning, RDS with final
snapshots) may require manual cleanup after destroy.

### Managing Secrets

**Never commit secrets to version control!**

**Options**:
1. **Terraform variables**: Use `-var` flag or `.tfvars` files (git-ignored)
2. **Environment variables**: `TF_VAR_<variable_name>`
3. **AWS Secrets Manager**: Use `aws_secretsmanager_secret` data source
4. **HashiCorp Vault**: Integrate with Vault provider

**Example with environment variables**:
```bash
export TF_VAR_db_password="secret-password"
terraform apply
```

## Troubleshooting

### Provider Authentication Errors

**Symptoms**: `Error: error configuring Terraform AWS Provider`

**Solutions**:
- Verify AWS credentials: `aws sts get-caller-identity`
- Check IAM permissions for required actions
- Verify region is set correctly
- Review provider configuration in `providers.tf`

### State Lock Errors

**Symptoms**: `Error: Error acquiring the state lock`

**Solutions**:
- Wait for other Terraform operations to complete
- Check for stale locks in DynamoDB (if using remote state)
- Force unlock if lock is stale: `terraform force-unlock <lock-id>`
- Verify no other Terraform processes are running

### Resource Creation Failures

**Symptoms**: Specific resources fail to create during `terraform apply`.

**Solutions**:
- Review error message for specific cause
- Check AWS service quotas: `aws service-quotas get-service-quota --service-code ec2 --quota-code L-0263D0A3`
- Verify IAM permissions for resource creation
- Check for conflicting resource names
- Review AWS CloudFormation events (if resource uses CFN)

### State Drift

**Symptoms**: Terraform state doesn't match actual AWS resources.

**Solutions**:
- Refresh state: `terraform refresh`
- Import missing resources: `terraform import <resource_type>.<name> <resource_id>`
- Remove resources from state if deleted outside Terraform: `terraform state rm <resource>`
- Review state file for inconsistencies

### Cost Management

**Symptoms**: Unexpected AWS costs.

**Solutions**:
- Review resource counts: `terraform state list | wc -l`
- Check for unused resources in AWS console
- Use AWS Cost Explorer to identify high-cost resources
- Review and adjust instance types and sizes
- Enable cost allocation tags and monitor spending

## Best Practices

### Infrastructure as Code

1. **Version control**: Commit all Terraform files to Git
2. **Code reviews**: Require reviews for infrastructure changes
3. **Modular design**: Break complex configurations into modules
4. **Documentation**: Document variable purposes and resource relationships
5. **Testing**: Test changes in development before production

### State Management

1. **Remote state**: Always use remote state (S3) for production
2. **State locking**: Enable DynamoDB locking to prevent conflicts
3. **State backup**: Enable S3 versioning on state bucket
4. **State encryption**: Enable encryption at rest for state files
5. **Access control**: Restrict access to state bucket via IAM

### Security

1. **Secrets management**: Never commit secrets; use external secret management
2. **Least privilege**: Grant minimum required IAM permissions
3. **Network isolation**: Use private subnets for databases and caches
4. **Encryption**: Enable encryption at rest and in transit
5. **Regular audits**: Review IAM policies and security groups quarterly

### Cost Optimization

1. **Right-sizing**: Choose appropriate instance types and sizes
2. **Reserved instances**: Use reserved instances for predictable workloads
3. **Auto-scaling**: Configure auto-scaling to match demand
4. **Lifecycle policies**: Use S3 lifecycle policies for cost savings
5. **Monitoring**: Monitor costs and set up billing alerts

## Additional Resources

- **Terraform Documentation**: https://www.terraform.io/docs
- **Terraform AWS Provider**: https://registry.terraform.io/providers/hashicorp/aws/
- **AWS Well-Architected Framework**: https://aws.amazon.com/architecture/well-architected/
- **Terraform Best Practices**: https://www.terraform.io/docs/cloud/guides/recommended-practices/
- **AWS Service Quotas**: https://docs.aws.amazon.com/servicequotas/

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
