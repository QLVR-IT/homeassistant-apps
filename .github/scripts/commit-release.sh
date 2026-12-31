#!/usr/bin/env bash
# Commit and push a prepared release, and name the pull request after it.
# Writes the commit to the output "sha" of the workflow step.
# Usage: commit-release.sh <branch> <pull request number> <title>
set -euo pipefail

branch=$1
number=$2
title=$3

# "[dependabot skip]" lets Dependabot keep updating its own pull request.
# "[skip actions]" prevents workflow runs that wait for manual approval.
git commit --quiet --all --message "Release ${title} [dependabot skip] [skip actions]"
git push origin "HEAD:${branch}"
gh api --silent --method PATCH "repos/${GITHUB_REPOSITORY}/pulls/${number}" \
    --field title="${title}"

sha=$(git rev-parse HEAD)
echo "sha=${sha}" >> "${GITHUB_OUTPUT}"
gh api --silent "repos/${GITHUB_REPOSITORY}/statuses/${sha}" \
    --field state=pending --field context="Checks" \
    --field target_url="${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}"
