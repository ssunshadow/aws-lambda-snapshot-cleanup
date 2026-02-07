#!/bin/bash
# Manual test script for Lambda function

set -e

FUNCTION_NAME=$(cd terraform && terraform output -raw lambda_function_name 2>/dev/null || echo "")

if [ -z "$FUNCTION_NAME" ]; then
    echo "Error: Lambda function name not found. Please deploy first using deploy.sh"
    exit 1
fi

echo "Testing Lambda function: $FUNCTION_NAME"
echo "Invoking function..."
echo ""

aws lambda invoke \
    --function-name "$FUNCTION_NAME" \
    --payload '{}' \
    response.json

echo ""
echo "Response:"
cat response.json | python3 -m json.tool

echo ""
echo "View recent logs:"
aws logs tail "/aws/lambda/$FUNCTION_NAME" --since 5m
