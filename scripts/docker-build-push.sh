#!/usr/bin/env bash
# Cut a release of workflow-engine via GitHub Actions on the Regere-AI repo.
#
# Images are NOT built locally. This triggers .github/workflows/docker-publish.yml on
# Regere-AI/workflow-engine, which takes the highest vX.Y.Z tag, bumps the patch, builds
# linux/amd64, pushes ghcr.io/regere-ai/workflow-engine:{X.Y.Z,X.Y,X,latest,sha-*,YYYYMMDD}
# and then pushes the git tag. See RELEASING.md.
#
# Usage:
#   ./scripts/docker-build-push.sh            # release from main on the regere remote
#   REF=some-branch ./scripts/docker-build-push.sh
#   WATCH=0 ./scripts/docker-build-push.sh    # trigger without following the run
#
# Prerequisites:
#   - gh auth login, with access to Regere-AI/workflow-engine
#   - the commit you want released is already pushed to the regere remote

set -euo pipefail

REPO="${REPO:-Regere-AI/workflow-engine}"
REF="${REF:-main}"
WORKFLOW="docker-publish.yml"

git fetch regere --tags --quiet
latest=$(git tag --list 'v*' --sort=-v:refname | { grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true; } | head -n1)
echo "Latest release tag: ${latest:-none} (next will be the patch bump)"
echo "Releasing $REPO@$REF ($(git rev-parse --short "regere/$REF" 2>/dev/null || echo '?'))"

gh workflow run "$WORKFLOW" --ref "$REF" -R "$REPO"

if [[ "${WATCH:-1}" == "1" ]]; then
  sleep 5
  run_id=$(gh run list -R "$REPO" --workflow "$WORKFLOW" --limit 1 --json databaseId -q '.[0].databaseId')
  gh run watch "$run_id" -R "$REPO" --exit-status
  git fetch regere --tags --quiet
  echo "Released: $(git tag --list 'v*' --sort=-v:refname | head -n1)"
fi
