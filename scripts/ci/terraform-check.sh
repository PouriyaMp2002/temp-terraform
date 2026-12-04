#!/usr/bin/env bash

set -euo pipefail

terraform fmt -check -recursive

for DIR in bootstrap environments/{dev,prod}/*
do
  if [ ! -d "$DIR" ]; then
    continue
  fi

  if ! compgen -G "$DIR/*.tf" > /dev/null; then
    continue
  fi

  echo "======================================"
  echo "Validating: $DIR"
  echo "======================================"

  terraform -chdir="$DIR" init \
    -backend=false \
    -input=false

  terraform -chdir="$DIR" validate
done