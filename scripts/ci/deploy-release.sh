#!/usr/bin/env bash

set -euo pipefail

ENVIRONMENT="${1:?Usage: deploy-release.sh dev|prod IMAGE_TAG}"
IMAGE_TAG="${2:?Release tag required}"
case "$ENVIRONMENT" in dev|prod) ;; *) exit 2 ;; esac
REGION="${AWS_REGION:-us-east-1}"
CLUSTER="platform-$ENVIRONMENT-eks"
export KUBECONFIG
KUBECONFIG=$(mktemp)
rm -f "$KUBECONFIG"
trap 'rm -f "$KUBECONFIG"' EXIT

if [[ ! "$IMAGE_TAG" =~ ^sha-[a-f0-9]{40}-[0-9]+-[0-9]+$ ]]
then
  echo "Invalid release tag"
  exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity \
  --query Account --output text)

REGISTRY="$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"

# Verify both images passed the security gate.
bash scripts/ci/scan-images.sh "$ENVIRONMENT" "$IMAGE_TAG"

# Connect to the private EKS endpoint.
aws eks update-kubeconfig \
  --name "$CLUSTER" \
  --region "$REGION" \
  --alias "$CLUSTER"

K=(kubectl --context "$CLUSTER" -n application)

declare -A NEW_IMAGE
declare -A OLD_IMAGE

# Verify current deployments and resolve new images.
for SERVICE in frontend backend
do
  "${K[@]}" rollout status \
    deployment/"$SERVICE" --timeout=60s

  DIGEST=$(aws ecr describe-images \
    --repository-name "platform/$ENVIRONMENT/$SERVICE" \
    --image-ids imageTag="$IMAGE_TAG" \
    --region "$REGION" \
    --query 'imageDetails[0].imageDigest' \
    --output text)

  if [[ ! "$DIGEST" =~ ^sha256:[a-f0-9]{64}$ ]]
  then
    echo "Invalid digest for $SERVICE"
    exit 1
  fi

  NEW_IMAGE[$SERVICE]="$REGISTRY/platform/$ENVIRONMENT/$SERVICE@$DIGEST"

  OLD_IMAGE[$SERVICE]=$(
    "${K[@]}" get deployment "$SERVICE" \
      -o jsonpath="{.spec.template.spec.containers[?(@.name=='$SERVICE')].image}"
  )

  if [ -z "${OLD_IMAGE[$SERVICE]}" ]
  then
    echo "Cannot identify current image for $SERVICE"
    exit 1
  fi

  echo "Current: ${OLD_IMAGE[$SERVICE]}"
  echo "New:     ${NEW_IMAGE[$SERVICE]}"
done

rollback() {
  echo "Deployment failed. Restoring previous images."

  for SERVICE in backend frontend
  do
    "${K[@]}" set image \
      deployment/"$SERVICE" \
      "$SERVICE=${OLD_IMAGE[$SERVICE]}" || true
  done

  for SERVICE in backend frontend
  do
    "${K[@]}" rollout status \
      deployment/"$SERVICE" \
      --timeout=300s || echo "Rollback needs investigation: $SERVICE"
  done
}

# Deploy backend before frontend.
for SERVICE in backend frontend
do
  echo "Deploying $SERVICE"

  if ! "${K[@]}" set image \
    deployment/"$SERVICE" \
    "$SERVICE=${NEW_IMAGE[$SERVICE]}"
  then
    rollback
    exit 1
  fi

  if ! "${K[@]}" rollout status \
    deployment/"$SERVICE" \
    --timeout=300s
  then
    rollback
    exit 1
  fi
done

if ! bash scripts/ci/smoke-release.sh "$CLUSTER"; then
  rollback
  exit 1
fi

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  printf '## Deployed %s release\nTag: `%s`\n' "$ENVIRONMENT" "$IMAGE_TAG" >> "$GITHUB_STEP_SUMMARY"
fi

echo "Release successfully deployed: $IMAGE_TAG"

"${K[@]}" get deployments
