#!/usr/bin/env bash

set -euo pipefail

ENVIRONMENT="${1:-dev}"

if [ "$ENVIRONMENT" != "dev" ]; then
  echo "Production planning is currently restricted."
  exit 1
fi

for STACK in network security data platform ingress observability
do
  DIR="environments/$ENVIRONMENT/$STACK"

  echo "Planning: $DIR"

  terraform -chdir="$DIR" init -input=false

  terraform -chdir="$DIR" plan \
    -input=false \
    -no-color
done