#!/usr/bin/env bash
# Run all linters on the repository in the current folder.
set -uo pipefail

status=0
run() {
    echo "== $1"
    "$@" || status=1
}

mapfile -t scripts < <(git ls-files --cached --others --exclude-standard '*.sh' '*/rootfs/*' \
    | xargs grep -lE '^#!.*bash')
mapfile -t dockerfiles < <(git ls-files --cached --others --exclude-standard '*Dockerfile')

run shellcheck "${scripts[@]}"
run hadolint "${dockerfiles[@]}"
run yamllint --strict .
run zizmor --no-progress --min-severity medium .

exit "${status}"
