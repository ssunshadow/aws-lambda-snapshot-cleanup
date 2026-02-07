# Architecture Diagram

## System Architecture

This document provides a detailed visual representation of the AWS Lambda Snapshot Cleanup solution architecture.

## High-Level Architecture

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
```

## Data Flow

### 1. Scheduled Trigger
```
EventBridge Rule (Daily Schedule)
    ↓
Invokes Lambda Function
```

### 2. Lambda Execution
```
Lambda Function Starts
    ↓
Assumes IAM Role
    ↓
Connects to EC2 Service (via NAT Gateway)
    ↓
Retrieves All Snapshots (OwnerIds=['self'])
    ↓
Filters Snapshots Older Than Threshold
    ↓
Deletes Old Snapshots
    ↓
Logs Results to CloudWatch
```

### 3. Network Flow
```
Lambda (Private Subnet)
    ↓
Security Group (HTTPS Egress)
    ↓
Route Table
    ↓
NAT Gateway
    ↓
Internet Gateway
    ↓
AWS EC2 API (HTTPS)
```

## Component Details

### EventBridge Rule
- Type: Scheduled Rule
- Schedule: `rate(1 day)` (configurable)
- Target: Lambda Function
- Purpose: Automatically trigger cleanup daily

### Lambda Function
- **Runtime**: Python 3.11
- **Timeout**: 300 seconds (5 minutes)
- **Memory**: Default (128 MB)
- **VPC**: Private subnet with NAT Gateway
- **Environment Variables**:
  - `SNAPSHOT_AGE_DAYS`: 365 (configurable)
  - `AWS_REGION`: us-west-2 (configurable)

### VPC Components
- **VPC**: 10.0.0.0/16
- **Private Subnet**: 10.0.1.0/24
- **NAT Gateway**: Required for outbound internet access
- **Internet Gateway**: Required for NAT Gateway
- **Route Table**: Routes private subnet traffic via NAT

### Security Group
- Inbound: None (Lambda doesn't accept inbound connections)
- Outbound: HTTPS (443) to 0.0.0.0/0 for AWS API calls

### IAM Role
- Trust Policy: Allows Lambda service to assume role
- Policies:
  - EC2 permissions (describe/delete snapshots)
  - VPC execution permissions
  - CloudWatch Logs permissions

### EC2 Service
- Operations:
  - `DescribeSnapshots`: List all snapshots
  - `DeleteSnapshot`: Delete identified old snapshots
- Scope: All snapshots owned by the account in the region

### CloudWatch
- Logs: Automatic log group creation
- Metrics: Automatic metric collection
- Retention: Default (never expire, configurable)

## Security Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Security Layers                       │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  1. Network Security                                      │
│     • Private subnet isolation                           │
│     • Security group egress rules                        │
│     • NAT Gateway for controlled internet access         │
│                                                           │
│  2. Identity & Access Management                         │
│     • IAM role with least privilege                      │
│     • Specific EC2 permissions only                      │
│     • No public access                                   │
│                                                           │
│  3. Execution Security                                    │
│     • VPC isolation                                      │
│     • Encrypted in transit (HTTPS)                      │
│     • CloudWatch logging for audit                      │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

## Cost Considerations

### Components with Costs:
- NAT Gateway: ~$0.045/hour + data processing
- Elastic IP: Free when attached to NAT Gateway
- Lambda: Pay per invocation (first 1M free)
- CloudWatch Logs: $0.50/GB ingested
- EventBridge: Free for scheduled rules

### Cost Optimization Tips:
- Use existing VPC infrastructure if available
- Consider VPC endpoints for AWS services (reduces NAT Gateway data costs)
- Set appropriate CloudWatch Logs retention
- Monitor Lambda execution time to optimize timeout

## Scalability

- Lambda: Automatically scales to handle concurrent executions
- VPC: Can add additional subnets for high availability
- NAT Gateway: Can handle multiple Lambda functions
- EventBridge: No limits on scheduled rules

## High Availability

Current design uses single AZ. For HA:
- Deploy Lambda in multiple subnets across AZs
- Use multiple NAT Gateways (one per AZ)
- Configure EventBridge with multiple targets
