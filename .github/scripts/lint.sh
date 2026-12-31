#!/usr/bin/env bash
# Run all linters with the versions from .github/tools.
# Usage: lint.sh
# With GH_TOKEN set, zizmor also checks the actions on GitHub.
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
docker build --quiet --tag lint "${root}/.github/tools" > /dev/null
docker run --rm --env GH_TOKEN --volume "${root}:/repo:ro" lint
