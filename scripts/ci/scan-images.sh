#!/usr/bin/env bash

set -euo pipefail

ENVIRONMENT="${1:?Environment required}"
IMAGE_TAG="${2:?Image tag required}"
REGION="${AWS_REGION:-us-east-1}"

MAX_ATTEMPTS=60
RETRY_INTERVAL=5

for SERVICE in frontend backend
do
  REPOSITORY="platform/$ENVIRONMENT/$SERVICE"

  echo "========================================"
  echo "Checking: $REPOSITORY:$IMAGE_TAG"

  DIGEST=$(aws ecr describe-images \
    --repository-name "$REPOSITORY" \
    --image-ids imageTag="$IMAGE_TAG" \
    --region "$REGION" \
    --query 'imageDetails[0].imageDigest' \
    --output text)

  if [[ ! "$DIGEST" =~ ^sha256:[a-f0-9]{64}$ ]]; then
    echo "ERROR: Invalid image digest"
    exit 1
  fi

  echo "Image digest: $DIGEST"

  COMPLETED=false
  RESULT=""

  for ((ATTEMPT=1; ATTEMPT<=MAX_ATTEMPTS; ATTEMPT++))
  do
    echo "Scan check: $ATTEMPT/$MAX_ATTEMPTS"

    if RESULT=$(aws ecr describe-image-scan-findings \
      --repository-name "$REPOSITORY" \
      --image-id imageDigest="$DIGEST" \
      --region "$REGION" \
      --no-paginate \
      --output json 2>&1); then

      STATUS=$(jq -er '.imageScanStatus.status' <<< "$RESULT")

      echo "Scan status: $STATUS"

      case "$STATUS" in
        COMPLETE)
          COMPLETED=true
          break
          ;;

        IN_PROGRESS|PENDING)
          echo "Waiting for scan..."
          ;;

        *)
          echo "ERROR: Unexpected scan status: $STATUS"
          echo "$RESULT"
          exit 1
          ;;
      esac

    else

      if [[ "$RESULT" == *ScanNotFoundException* ]]; then
        echo "Scan not available yet. Retrying..."
      else
        echo "$RESULT"
        exit 1
      fi

    fi

    sleep "$RETRY_INTERVAL"
  done

  if [[ "$COMPLETED" != true ]]; then
    echo "ERROR: Scan did not complete."
    exit 1
  fi

  FINDINGS=$(jq -ce '
    .imageScanFindings as $f |
    if ($f.findingSeverityCounts | type) == "object" then
      $f.findingSeverityCounts
    elif ($f.findings == []) and
         ($f.imageScanCompletedAt != null) and
         (.nextToken == null) then
      {}
    else
      error("Missing or invalid scan findings")
    end
  ' <<< "$RESULT")

  echo "Vulnerability findings:"
  echo "$FINDINGS" | jq .

  CRITICAL=$(jq -er '.CRITICAL // 0' <<< "$FINDINGS")
  HIGH=$(jq -er '.HIGH // 0' <<< "$FINDINGS")

  if [[ ! "$CRITICAL" =~ ^[0-9]+$ ]] ||
     [[ ! "$HIGH" =~ ^[0-9]+$ ]]; then
    echo "ERROR: Invalid vulnerability counts"
    exit 1
  fi

  echo "CRITICAL: $CRITICAL"
  echo "HIGH: $HIGH"

  if (( CRITICAL > 0 || HIGH > 0 )); then
    echo "Security gate FAILED for $SERVICE"
    exit 1
  fi

  echo "Security gate PASSED for $SERVICE"

done

echo "========================================"
echo "All image security checks passed."