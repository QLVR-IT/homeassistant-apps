#!/usr/bin/env bash
# Check that every app is part of the automation, and print all apps as JSON.
# Usage: check-apps.sh
set -euo pipefail

apps=()
errors=0

# Check a condition: require <app> <what is missing> <command...>
require() {
    local app=$1 message=$2
    shift 2
    if ! "$@"; then
        echo "${app}: ${message}" >&2
        errors=$((errors + 1))
    fi
}

for config in */config.yaml; do
    app=${config%/*}
    apps+=("${app}")
    version=$(sed -nE 's/^version: "([0-9.]+)"$/\1/p' "${config}")

    require "${app}" "no version in quotes in config.yaml" test -n "${version}"
    require "${app}" "no changelog entry for version ${version}" \
        grep -q "^# ${version//./\\.} (" "${app}/CHANGELOG.md"
    require "${app}" "no Dockerfile" test -f "${app}/Dockerfile"
    require "${app}" "no test in .github/tests/${app}.sh" test -x ".github/tests/${app}.sh"
    require "${app}" "no entry in .github/dependabot.yml" \
        grep -qE "^ +directory: /${app}$" .github/dependabot.yml
    require "${app}" "not in README.md" grep -qF "(./${app})" README.md
    for language in en nl; do
        require "${app}" "no translation for ${language}" \
            test -f "${app}/translations/${language}.yaml"
    done
done

[[ "${errors}" -eq 0 ]] || exit 1
printf '%s\n' "${apps[@]}" | jq --raw-input --slurp --compact-output 'split("\n") - [""]'
