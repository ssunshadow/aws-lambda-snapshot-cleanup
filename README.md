# AWS Lambda EC2 Snapshot Cleanup

This project implements an automated solution for cleaning up old EC2 snapshots using AWS Lambda. The Lambda function runs within a VPC and automatically deletes snapshots older than one year (configurable).

## Overview

The solution consists of:

1. AWS Lambda Function: Python-based function that identifies and deletes EC2 snapshots older than one year
2. VPC Infrastructure: Private subnet with NAT Gateway for Lambda to access AWS APIs
3. IAM Role: Proper permissions for Lambda to describe and delete snapshots
4. EventBridge Rule: Scheduled trigger to run the cleanup function daily
5. CloudWatch Logs: Automatic logging for monitoring and debugging

## Architecture

Components and their relationships:

```
┌─────────────────────────────────────────────────────────────────┐
│                         AWS Cloud                                │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                    EventBridge                            │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │  Scheduled Rule (Daily)                             │  │
│  │  │  Schedule: rate(1 day)                              │  │
│  │  └──────────────────┬─────────────────────────────────┘  │
│  └─────────────────────┼─────────────────────────────────────┘  │
│                        │ Invokes                                 │
│                        ▼                                         │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                      VPC                                  │
│  │              CIDR: 10.0.0.0/16                           │
│  │                                                           │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │           Private Subnet                            │
│  │  │           CIDR: 10.0.1.0/24                        │
│  │  │                                                      │
│  │  │  ┌──────────────────────────────────────────────┐  │
│  │  │  │         Lambda Function                       │  │
│  │  │  │  • Runtime: Python 3.11                      │  │
│  │  │  │  • Timeout: 300s                             │  │
│  │  │  │  • Handler: lambda_function.lambda_handler  │  │
│  │  │  └──────────────────┬───────────────────────────┘  │
│  │  │                     │                               │
│  │  │  ┌──────────────────▼───────────────────────────┐  │
│  │  │  │      Security Group                           │  │
│  │  │  │  • Egress: HTTPS (443) → 0.0.0.0/0          │  │
│  │  │  └──────────────────────────────────────────────┘  │
│  │  └──────────────────┬─────────────────────────────────┘  │
│  │                     │ Routes via                          │
│  │                     ▼                                     │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │         Route Table                                 │  │
│  │  │  • 0.0.0.0/0 → NAT Gateway                         │  │
│  │  └──────────────────┬─────────────────────────────────┘  │
│  │                     │                                     │
│  │                     ▼                                     │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │         NAT Gateway                                │  │
│  │  │  • Elastic IP attached                             │  │
│  │  └──────────────────┬─────────────────────────────────┘  │
│  │                     │                                     │
│  │                     ▼                                     │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │      Internet Gateway                              │  │
│  │  └────────────────────────────────────────────────────┘  │
│  └──────────────────────────────────────────────────────────┘  │
│                        │                                         │
│                        │ HTTPS (443)                             │
│                        ▼                                         │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                    EC2 Service                           │
│  │  • Describe Snapshots                                    │
│  │  • Delete Snapshots                                      │
│  │  • Region: us-west-2 (configurable)                     │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                    IAM                                    │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │  Lambda Execution Role                              │  │
│  │  │  ┌──────────────────────────────────────────────┐  │
│  │  │  │  Policies:                                    │  │
│  │  │  │  • EC2: DescribeSnapshots, DeleteSnapshot    │  │
│  │  │  │  • VPC: AWSLambdaVPCAccessExecutionRole     │  │
│  │  │  │  • Logs: CreateLogGroup, PutLogEvents        │  │
│  │  │  └──────────────────────────────────────────────┘  │
│  │  └────────────────────────────────────────────────────┘  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                CloudWatch                                │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │  Logs: /aws/lambda/snapshot-cleanup                │  │
│  │  │  • Execution logs                                  │  │
│  │  │  • Error logs                                     │  │
│  │  │  • Summary information                            │  │
│  │  └────────────────────────────────────────────────────┘  │
│  │  ┌────────────────────────────────────────────────────┐  │
│  │  │  Metrics: AWS/Lambda                               │  │
│  │  │  • Invocations                                     │  │
│  │  │  • Duration                                        │  │
│  │  │  • Errors                                          │  │
│  │  │  • Throttles                                       │  │
│  │  └────────────────────────────────────────────────────┘  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘

Data Flow:
──────────
1. EventBridge Rule triggers Lambda function daily
2. Lambda assumes IAM role with EC2 and VPC permissions
3. Lambda connects to EC2 service via NAT Gateway (HTTPS)
4. Lambda queries all snapshots and identifies old ones
5. Lambda deletes old snapshots
6. Lambda writes logs and metrics to CloudWatch
```

## Infrastructure as Code (IaC)

### Why Terraform?

Terraform was chosen as the IaC tool for the following reasons:

1. Multi-cloud Support: Terraform supports multiple cloud providers
2. State Management: Can easily track infrastructure changes (state)
3. Modularity: Easy to create reusable modules
4. Declarative Syntax: Clear, readable configuration files
5. Plan Before Apply: Preview changes before making them

### Infrastructure Components

The Terraform configuration creates:

1. VPC (`10.0.0.0/16` by default)
   - DNS hostnames and support enabled
   
2. Private Subnet (`10.0.1.0/24` by default)
   - Located in an available availability zone
   
3. Internet Gateway
   - Required for NAT Gateway to access the internet
   
4. NAT Gateway with Elastic IP
   - Allows Lambda in private subnet to access AWS APIs
   - Required for outbound HTTPS connections
   
5. Route Table
   - Routes private subnet traffic through NAT Gateway
   
6. Security Group
   - Allows outbound HTTPS (port 443) for AWS API calls
   
7. IAM Role and Policies
   - EC2 permissions: `DescribeSnapshots`, `DeleteSnapshot`, `DescribeTags`
   - VPC execution permissions
   - CloudWatch Logs permissions
   
8. Lambda Function
   - Python 3.11 runtime
   - 5-minute timeout
   - VPC configuration (subnet and security group)
   - Environment variables for configuration
   
9. EventBridge Rule
   - Daily schedule (configurable)
   - Invokes Lambda function
   
10. Lambda Permission
    - Allows EventBridge to invoke the Lambda function

## Prerequisites

Before deploying, ensure you have:

1. AWS Account with appropriate permissions
2. AWS CLI installed and configured
   ```bash
   aws configure
   ```
3. Terraform (>= 1.0) installed
   - Download from: https://www.terraform.io/downloads
4. Python 3.11 (for local testing, Lambda uses AWS runtime)
5. zip utility (for creating deployment package)

### Required AWS Permissions

Your AWS credentials need permissions to create:
- VPC, Subnets, Internet Gateways, NAT Gateways
- IAM Roles and Policies
- Lambda Functions
- EventBridge Rules
- Security Groups
- Route Tables

## Deployment

### Option 1: Using Deployment Scripts (Recommended)

#### Linux/macOS:
```bash
chmod +x deploy.sh
./deploy.sh
```

#### Windows (PowerShell):
```powershell
.\deploy.ps1
```


#### Step 2: Configure Terraform Variables

Copy the example variables file and modify as needed:
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your preferred values
```

#### Step 3: Initialize Terraform

```bash
cd terraform
terraform init
```

#### Step 4: Review and Apply

```bash
# Review the planned changes
terraform plan

# Apply the configuration
terraform apply
```

#### Step 5: Verify Deployment

```bash
# View outputs
terraform output

# Test the Lambda function manually
aws lambda invoke --function-name <function-name> response.json
```

## Configuration

### Terraform Variables

Edit `terraform/terraform.tfvars` or pass variables via command line:

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region for resources | `us-west-2` |
| `project_name` | Project name for resource naming | `snapshot-cleanup` |
| `vpc_cidr` | CIDR block for VPC | `10.0.0.0/16` |
| `private_subnet_cidr` | CIDR block for private subnet | `10.0.1.0/24` |
| `snapshot_age_days` | Age threshold in days | `365` |
| `schedule_expression` | EventBridge schedule | `rate(1 day)` |

### Lambda Environment Variables

The Lambda function uses these environment variables (set automatically by Terraform):

- `SNAPSHOT_AGE_DAYS`: Number of days after which snapshots are deleted (default: 365)
- `AWS_REGION`: AWS region for EC2 operations

### Schedule Expression Examples

- Daily at 2 AM UTC: `cron(0 2 * * ? *)`
- Weekly: `rate(7 days)`
- Every 12 hours: `rate(12 hours)`

## Configuring Lambda VPC Settings

The Lambda function is automatically configured to run in the VPC by Terraform. The configuration includes:

- **Subnet IDs**: Private subnet ID (from Terraform output)
- **Security Group IDs**: Lambda security group ID (from Terraform output)

These are set automatically in `terraform/main.tf`:

```hcl
vpc_config {
  subnet_ids         = [aws_subnet.private.id]
  security_group_ids = [aws_security_group.lambda.id]
}
```

If you need to modify these manually after deployment:

```bash
aws lambda update-function-configuration \
  --function-name <function-name> \
  --vpc-config SubnetIds=<subnet-id>,SecurityGroupIds=<sg-id>
```

## Monitoring

### CloudWatch Logs

The Lambda function automatically logs to CloudWatch Logs. View logs:

```bash
# List log groups
aws logs describe-log-groups --log-group-name-prefix /aws/lambda/

# View recent logs
aws logs tail /aws/lambda/<function-name> --follow
```

Or via AWS Console:
1. Go to CloudWatch → Log groups
2. Find `/aws/lambda/<function-name>`

### CloudWatch Metrics

Monitor Lambda execution metrics:

1. AWS Console: CloudWatch → Metrics → Lambda
2. Key Metrics:
   - `Invocations`: Number of times function is invoked
   - `Duration`: Execution time
   - `Errors`: Number of errors
   - `Throttles`: Number of throttled invocations

### Lambda Function Response

The function returns a summary JSON:

```json
{
  "statusCode": 200,
  "total_snapshots": 150,
  "old_snapshots_found": 12,
  "deleted_count": 11,
  "failed_count": 1,
  "snapshot_age_days": 365,
  "region": "us-west-2"
}
```

### Setting Up Alarms

Create CloudWatch alarms for monitoring:

```bash
aws cloudwatch put-metric-alarm \
  --alarm-name lambda-snapshot-cleanup-errors \
  --alarm-description "Alert on Lambda errors" \
  --metric-name Errors \
  --namespace AWS/Lambda \
  --statistic Sum \
  --period 300 \
  --threshold 1 \
  --comparison-operator GreaterThanOrEqualToThreshold \
  --evaluation-periods 1 \
  --dimensions Name=FunctionName,Value=<function-name>
```

## Assumptions

The following assumptions were made during implementation:

1. AWS Region: Default region is `us-west-2` (configurable via Terraform)
2. Snapshot Ownership: Only snapshots owned by the account (`OwnerIds=['self']`) are processed
3. Snapshot Age: Default threshold is 365 days (1 year), configurable via environment variable
4. VPC Configuration: Lambda runs in a private subnet with NAT Gateway for internet access
5. Error Handling: Snapshots in use or not found are logged but don't fail the entire operation
6. Schedule: Default execution is daily (configurable via EventBridge rule)
7. Permissions: Lambda has permissions to describe and delete all snapshots in the region
8. Runtime: Python 3.11 (latest stable at time of implementation)

## Troubleshooting

### Lambda Function Not Executing

1. Check EventBridge Rule:
   ```bash
   aws events describe-rule --name <rule-name>
   ```

2. Check Lambda Permissions:
   ```bash
   aws lambda get-policy --function-name <function-name>
   ```

3. Check CloudWatch Logs for errors

### Lambda Cannot Access EC2 API

1. Check VPC Configuration: Ensure NAT Gateway is running
2. Check Security Group: Verify outbound HTTPS (443) is allowed
3. Check IAM Permissions: Verify Lambda role has EC2 permissions

### Snapshots Not Being Deleted

1. Check Logs: Review CloudWatch Logs for specific error messages
2. Verify Age: Check if snapshots are actually older than threshold
3. Check Permissions: Ensure Lambda has `ec2:DeleteSnapshot` permission
4. Check Snapshot State: Snapshots in use cannot be deleted

### Terraform Errors

1. State Lock: If Terraform is stuck, check for state locks:
   ```bash
   terraform force-unlock <lock-id>
   ```

2. Provider Version: Ensure AWS provider version is compatible:
   ```bash
   terraform providers
   ```

## Cleanup

To destroy all resources:

```bash
cd terraform
terraform destroy
```

Warning: This will delete all infrastructure including VPC, NAT Gateway, Lambda function, and EventBridge rules.


