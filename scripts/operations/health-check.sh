#!/usr/bin/env bash

set -euo pipefail

export AWS_DEFAULT_REGION=us-east-1

CLUSTER="platform-dev-eks"
DATABASE="platform-dev-postgres"
CONTEXT="platform-dev"

echo "=== AWS Identity ==="

aws sts get-caller-identity

echo "=== EKS Status ==="

aws eks describe-cluster \
  --name "$CLUSTER" \
  --query 'cluster.status' \
  --output text

echo "=== Kubernetes Nodes ==="

kubectl --context "$CONTEXT" get nodes

echo "=== Kubernetes Workloads ==="

kubectl --context "$CONTEXT" get pods -A

echo "=== Persistent Storage ==="

kubectl --context "$CONTEXT" get pvc -A

echo "=== Database Status ==="

aws rds describe-db-instances \
  --db-instance-identifier "$DATABASE" \
  --query 'DBInstances[0].DBInstanceStatus' \
  --output text

echo "=== Load Balancer ==="

ALB_DNS=$(aws elbv2 describe-load-balancers \
  --names platform-dev-alb \
  --query 'LoadBalancers[0].DNSName' \
  --output text)

echo "$ALB_DNS"

echo "=== Frontend Health ==="

curl -fsS --max-time 15 \
  -o /dev/null \
  "http://$ALB_DNS/"

echo "Frontend: OK"

echo "=== Backend Health ==="

curl -fsS --max-time 15 \
  "http://$ALB_DNS/api"

echo
echo "Health check completed."