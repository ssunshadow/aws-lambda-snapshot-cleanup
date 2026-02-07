# Project Structure

```
aws-lambda-snapshot-cleanup/
│
├── README.md                          # Main documentation
├── QUICKSTART.md                      # Quick deployment guide
├── ARCHITECTURE.md                    # Detailed architecture diagrams
├── PROJECT_STRUCTURE.md               # This file
├── .gitignore                         # Git ignore rules
│
├── lambda/                            # Lambda function code
│   ├── lambda_function.py            # Main Lambda handler
│   └── requirements.txt              # Python dependencies
│
├── terraform/                         # Infrastructure as Code
│   ├── main.tf                       # Main Terraform configuration
│   ├── variables.tf                  # Variable definitions
│   ├── outputs.tf                    # Output values
│   ├── terraform.tfvars.example      # Example variables file
│   └── .gitignore                    # Terraform-specific ignores
│
├── deploy.sh                         # Linux/macOS deployment script
├── deploy.ps1                        # Windows deployment script
├── test-lambda.sh                    # Linux/macOS test script
└── test-lambda.ps1                   # Windows test script
```

## File Descriptions

### Documentation
- Readme.md =  documentation with deployment, configuration, and troubleshooting
- QUICKSTART.md =  Fast-track deployment guide
- ARCHITECTURE.md =  Detailed architecture diagrams and component descriptions
- PROJECT_STRUCTURE.md: Project organization overview

### Lambda Function
- lambda/lambda_function.py: Python code that identifies and deletes old EC2 snapshots
- lambda/requirements.txt: Python package dependencies (boto3, botocore)

### Infrastructure
- terraform/main.tf: Terraform configuration for AWS resources
- terraform/variables.tf: Configurable variables with defaults
- terraform/outputs.tf: Output values for deployed resources
- terraform/terraform.tfvars.example: Example configuration file

### Scripts
- deploy.sh / deploy.ps1: Automated deployment scripts (bash/powershell)
- test-lambda.sh / test-lambda.ps1: Manual testing scripts


### Infrastructure Components (Terraform)
1. VPC (10.0.0.0/16)
2. Private Subnet (10.0.1.0/24)
3. Internet Gateway
4. NAT Gateway with Elastic IP
5. Route Table
6. Security Group
7. IAM Role and Policies
8. Lambda Function
9. EventBridge Rule
10. Lambda Permission

### Lambda Function Features
- Lists all EC2 snapshots owned by the account
- Filters snapshots older than one year (default: 365 days)
- Deletes old snapshots
- error handling
- logging
- Returns execution summary

## Deployment Artifacts

After deployment, the following will be created:
- `lambda_function.zip`: Lambda deployment package (generated during deployment)
- Terraform state files (in `terraform/` directory)


