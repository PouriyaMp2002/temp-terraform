#!/usr/bin/env bash

set -euo pipefail

IMAGE_TAG="${1:?Usage: render-dev-release.sh IMAGE_TAG}"
REGION="${AWS_REGION:-us-east-1}"

ACCOUNT_ID=$(aws sts get-caller-identity \
  --query Account \
  --output text)

REGISTRY="$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"

BUCKET=$(terraform \
  -chdir=environments/dev/data \
  output -raw assets_bucket_name)

DB_SECRET=$(terraform \
  -chdir=environments/dev/data \
  output -raw backend_database_secret_name)

FRONTEND_DIGEST=$(aws ecr describe-images \
  --region "$REGION" \
  --repository-name platform/dev/frontend \
  --image-ids imageTag="$IMAGE_TAG" \
  --query 'imageDetails[0].imageDigest' \
  --output text)

BACKEND_DIGEST=$(aws ecr describe-images \
  --region "$REGION" \
  --repository-name platform/dev/backend \
  --image-ids imageTag="$IMAGE_TAG" \
  --query 'imageDetails[0].imageDigest' \
  --output text)

for DIGEST in "$FRONTEND_DIGEST" "$BACKEND_DIGEST"
do
  if [[ ! "$DIGEST" =~ ^sha256:[a-f0-9]{64}$ ]]
  then
    echo "ERROR: Invalid image digest: $DIGEST"
    exit 1
  fi
done

mkdir -p kubernetes/overlays/dev

cat > kubernetes/overlays/dev/kustomization.yaml <<EOF
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

namespace: application

resources:
  - ../../workloads

images:
  - name: platform-frontend
    newName: $REGISTRY/platform/dev/frontend
    digest: $FRONTEND_DIGEST

  - name: platform-backend
    newName: $REGISTRY/platform/dev/backend
    digest: $BACKEND_DIGEST

configMapGenerator:
  - name: backend-config
    literals:
      - AWS_REGION=$REGION
      - AWS_DEFAULT_REGION=$REGION
      - AWS_EC2_METADATA_DISABLED=true
      - DB_SECRET_ID=$DB_SECRET
      - ASSETS_BUCKET=$BUCKET
      - DB_SSL_CERT=/certs/global-bundle.pem
EOF

echo "Development release generated successfully."
echo "Release:  $IMAGE_TAG"
echo "Frontend: $FRONTEND_DIGEST"
echo "Backend:  $BACKEND_DIGEST"