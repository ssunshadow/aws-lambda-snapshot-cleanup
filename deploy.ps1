# PowerShell deployment script for AWS Lambda Snapshot Cleanup

Write-Host "=== AWS Lambda Snapshot Cleanup Deployment ===" -ForegroundColor Cyan

# Check if AWS CLI is installed
try {
    $null = Get-Command aws -ErrorAction Stop
} catch {
    Write-Host "Error: AWS CLI is not installed. Please install it first." -ForegroundColor Red
    exit 1
}

# Check if Terraform is installed
try {
    $null = Get-Command terraform -ErrorAction Stop
} catch {
    Write-Host "Error: Terraform is not installed. Please install it first." -ForegroundColor Red
    exit 1
}

# Check if Python is installed
try {
    $null = Get-Command python -ErrorAction Stop
} catch {
    Write-Host "Error: Python is not installed. Please install it first." -ForegroundColor Red
    exit 1
}

Write-Host "Step 1: Creating Lambda deployment package..." -ForegroundColor Yellow
Set-Location lambda

# Create deployment package
Compress-Archive -Path lambda_function.py -DestinationPath ..\lambda_function.zip -Force

# If you have dependencies, uncomment the following:
# pip install -r requirements.txt -t .
# Compress-Archive -Path * -DestinationPath ..\lambda_function.zip -Force

Set-Location ..

Write-Host "Step 2: Initializing Terraform..." -ForegroundColor Yellow
Set-Location terraform
terraform init

Write-Host "Step 3: Planning Terraform deployment..." -ForegroundColor Yellow
terraform plan -out=tfplan

Write-Host "Step 4: Applying Terraform configuration..." -ForegroundColor Yellow
$confirm = Read-Host "Do you want to proceed with the deployment? (yes/no)"
if ($confirm -ne "yes") {
    Write-Host "Deployment cancelled." -ForegroundColor Yellow
    exit 0
}

terraform apply tfplan

Write-Host "=== Deployment Complete ===" -ForegroundColor Green
Write-Host "Lambda function has been deployed successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "To view outputs, run: cd terraform && terraform output" -ForegroundColor Cyan
