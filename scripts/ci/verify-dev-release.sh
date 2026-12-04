#!/usr/bin/env bash
set -euo pipefail
TAG=${1:?Release tag required}
[[ "$TAG" =~ ^sha-([a-f0-9]{40})-([0-9]+)-([0-9]+)$ ]] || exit 2
SHA=${BASH_REMATCH[1]}; RUN=${BASH_REMATCH[2]}; ATTEMPT=${BASH_REMATCH[3]}
RUN_JSON=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$RUN/attempts/$ATTEMPT")
jq -e --arg sha "$SHA" '.head_sha == $sha and .head_branch == "main" and .status == "completed" and .conclusion == "success" and (.path | endswith(".github/workflows/build-platform-images.yml"))' <<< "$RUN_JSON" >/dev/null
JOBS=$(gh api --paginate --slurp "repos/$GITHUB_REPOSITORY/actions/runs/$RUN/attempts/$ATTEMPT/jobs?per_page=100")
jq -e --arg sha "$SHA" 'any(.[].jobs[]; .name == "build" and .head_sha == $sha and .conclusion == "success") and any(.[].jobs[]; (.name | endswith("Deploy development release")) and .head_sha == $sha and .conclusion == "success" and any(.steps[]?; .name == "Deploy release" and .conclusion == "success"))' <<< "$JOBS" >/dev/null
echo "Verified successful build and automatic development deployment: $TAG"
