# PowerShell script to manually test Lambda function

$functionName = terraform -chdir=terraform output -raw lambda_function_name 2>$null

if (-not $functionName) {
    Write-Host "Error: Lambda function name not found. Please deploy first using deploy.ps1" -ForegroundColor Red
    exit 1
}

Write-Host "Testing Lambda function: $functionName" -ForegroundColor Cyan
Write-Host "Invoking function..." -ForegroundColor Yellow
Write-Host ""

aws lambda invoke `
    --function-name $functionName `
    --payload '{}' `
    response.json

Write-Host ""
Write-Host "Response:" -ForegroundColor Green
Get-Content response.json | ConvertFrom-Json | ConvertTo-Json -Depth 10

Write-Host ""
Write-Host "View recent logs:" -ForegroundColor Yellow
aws logs tail "/aws/lambda/$functionName" --since 5m
