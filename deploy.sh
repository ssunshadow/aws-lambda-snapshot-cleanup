#!/bin/bash
# Deployment script for AWS Lambda Snapshot Cleanup

set -e

echo "=== AWS Lambda Snapshot Cleanup Deployment ==="

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed. Please install it first."
    exit 1
fi

# Check if Terraform is installed
if ! command -v terraform &> /dev/null; then
    echo "Error: Terraform is not installed. Please install it first."
    exit 1
fi

# Check if Python is installed
if ! command -v python3 &> /dev/null; then
    echo "Error: Python 3 is not installed. Please install it first."
    exit 1
fi

echo "Step 1: Creating Lambda deployment package..."
cd lambda

# Create deployment package
zip -r ../lambda_function.zip lambda_function.py

# If you have dependencies, uncomment the following:
# pip3 install -r requirements.txt -t .
# zip -r ../lambda_function.zip .

cd ..

echo "Step 2: Initializing Terraform..."
cd terraform
terraform init

echo "Step 3: Planning Terraform deployment..."
terraform plan -out=tfplan

echo "Step 4: Applying Terraform configuration..."
read -p "Do you want to proceed with the deployment? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled."
    exit 0
fi

terraform apply tfplan

echo "=== Deployment Complete ==="
echo "Lambda function has been deployed successfully!"
echo ""
echo "To view outputs, run: cd terraform && terraform output"
