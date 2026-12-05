# InfraBlueprint

In this task, I used Terraform to define a two-tier AWS environment for Vela Payments. It provisions a public EC2 instance, a private PostgreSQL database, and an S3 bucket for application assets.

## Architecture

![InfraBlueprint architecture showing a VPC with two Availability Zones, public EC2, private RDS, and separate S3 buckets for assets and Terraform state](architecture.png)

The custom VPC uses `10.0.0.0/16` by default and has one public and one private subnet in each of two Availability Zones. One Amazon EC2 instance runs in the first public subnet. The second public subnet has no instance.

The RDS subnet group includes both private subnets. RDS places one PostgreSQL instance in one of those subnet as seen in the diagram. The database cannot be access publicly, and `db-sg` allows TCP 5432 from `web-sg` only. The web security group allows inbound TCP 80 and 443 from the internet, SSH from the allowed IPv4 CIDR, and all outbound IPv4 traffic.

The versioned assets bucket blocks public access. The EC2 instance profile grants only `s3:GetObject` and `s3:PutObject` on objects in that bucket and the Terraform state lives in a separate S3 bucket.

## Setup and verification

1. Install Terraform 1.5 or later. Select your AWS CLI profile with `AWS_PROFILE` and verify access with `aws sts get-caller-identity`.
2. In the S3 console, create a general-purpose state bucket. Enable **Block all public access**, **Bucket Versioning**, and **SSE-S3** encryption.
3. In [`infra/main.tf`](infra/main.tf), set the S3 backend's `bucket` and `region` to match your state bucket.
4. From `InfraBlueprint/infra`, initialize, validate, and preview the configuration:

   ```bash
   terraform init
   terraform validate
   terraform plan -var-file="../example.tfvars"
   ```

If `aws sts get-caller-identity --profile default` succeeds after `aws login` but Terraform reports **No valid credential sources found**, add this profile to `~/.aws/config`. It lets Terraform use the AWS CLI's temporary credentials. See the [AWS credential process setup](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html).

```ini
[profile terraform]
credential_process = aws configure export-credentials --profile default --format process
region = us-east-1
```

Set `AWS_PROFILE=terraform` in your terminal and rerun Terraform.

To plan with your own settings, put them in the Git-ignored `InfraBlueprint/local.tfvars` and use `-var-file="../local.tfvars"`. Use a unique assets bucket name and your public IPv4 address with a `/32` prefix for SSH. Restrict access to the state bucket because it can contain the database password.

## Variables

All inputs are declared in [`infra/variables.tf`](infra/variables.tf). Use [`example.tfvars`](example.tfvars) to preview the configuration.

| Variable | Type | Purpose |
| --- | --- | --- |
| `aws_region` | `string` | AWS provider region for the managed resources. |
| `vpc_cidr` | `string` | VPC CIDR from which the four subnet ranges are derived. Defaults to `10.0.0.0/16`. |
| `allowed_ssh_cidr` | `string` | IPv4 CIDR allowed to SSH to EC2. Use your public IP with `/32` for your own deployment. |
| `db_username` | `string` | RDS master username. Marked sensitive and has no default. |
| `db_password` | `string` | RDS master password. Marked sensitive and has no default. |
| `s3_bucket_name` | `string` | Globally unique name for the application assets bucket. |

The outputs are the EC2 public IP, the RDS connection endpoint, and the assets bucket name.

## Design decisions

- **Private database subnets.** This is better because it ensures RDS cannot be accessed from outside the VPC. In addition, referencing `web-sg` in the PostgreSQL rule means the database does not depend on a fixed web instance IP.
- **EC2 instance profile for S3.** This ensures that the instance receives temporary AWS credentials scoped to reading and writing objects in the assets bucket.
- **Separate Terraform state bucket.** This ensure that the Terraform backend is independent of the application infrastructure.
