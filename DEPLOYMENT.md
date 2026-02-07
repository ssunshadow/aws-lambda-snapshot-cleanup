
## Prerequisites Check

```bash
# Check AWS CLI
aws --version

# Check Terraform
terraform version

# Check Python
python3 --version
```
## Deployment

### Step 1: Configure AWS Credentials

```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Enter default region (e.g., us-west-2)
# Enter default output format (json)
```

### Step 2: Configure Variables (Optional)

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars if you want to change defaults
cd ..
```

### Step 3: Deploy

**Linux/macOS:**
```bash
chmod +x deploy.sh
./deploy.sh
```

**Windows:**
```powershell
.\deploy.ps1
```

### Step 4: Verify

```bash
# View Terraform outputs
cd terraform
terraform output

# Test Lambda manually
cd ..
chmod +x test-lambda.sh
./test-lambda.sh
```

## Infrastructure That Gets Created

- VPC with private subnet
- NAT Gateway for internet access
- Lambda function in VPC
- IAM role with proper permissions
- EventBridge rule (daily schedule)
- CloudWatch Logs group

## Tweaks that can be made

- Check CloudWatch Logs after 24 hours
- Modify the schedule `schedule_expression` in Terraform if needed
- Change the age threshold -  Update `snapshot_age_days` variable
- Alerts?: Create CloudWatch alarms for errors

## Cleanup

To remove all resources:

```bash
cd terraform
terraform destroy
```

