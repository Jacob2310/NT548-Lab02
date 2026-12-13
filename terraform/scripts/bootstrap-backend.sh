#!/usr/bin/env bash
# Tạo S3 bucket + DynamoDB table để lưu Terraform state (chạy 1 lần).
# Cách dùng: ./bootstrap-backend.sh <bucket-name> [region] [dynamodb-table]
set -euo pipefail

BUCKET="${1:?Cần truyền tên bucket}"
REGION="${2:-us-east-1}"
TABLE="${3:-nt548-terraform-locks}"

if [ "$REGION" = "us-east-1" ]; then
  aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
else
  aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
    --create-bucket-configuration LocationConstraint="$REGION"
fi
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

aws dynamodb create-table --table-name "$TABLE" --region "$REGION" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST || echo "Table $TABLE có thể đã tồn tại"

echo "Backend sẵn sàng: bucket=$BUCKET table=$TABLE region=$REGION"
