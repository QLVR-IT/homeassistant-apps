#!/usr/bin/env bash
# Turn updates in the Dockerfile of an app into a new version with a changelog.
# Prints the name and new version of every app that it changed.
# Usage: prepare-release.sh <git ref to compare with> <pull request URL> <bot name>
set -euo pipefail

base=$1
pull_request=$2
bot=$3
credit="@[${bot}[bot]](https://github.com/apps/${bot}) ([#${pull_request##*/}](${pull_request}))"

app_version() { sed -nE 's/^version: "([0-9.]+)"$/\1/p'; }

# List the images of a Dockerfile as "<image> <name>". The name is optional and
# comes from a comment above FROM: "# changelog: <name>"
images() {
    awk '
        /^# changelog: / { name = substr($0, 14); next }
        $1 == "FROM" { print ($2 ~ /^--/ ? $3 : $2), name }
        { name = "" }
    '
}

# List the Alpine packages of a Dockerfile as "<package>>=<version>"
packages() {
    grep -oE '"[a-z0-9._+-]+>=[^"]+"' | tr -d '"' || true
}

# Print the version in an image tag, without a prefix such as "alpine-"
tag_version() {
    [[ "${1##*:}" =~ [0-9]+(\.[0-9]+)* ]] || {
        echo "No version in $1" >&2
        return 1
    }
    echo "${BASH_REMATCH[0]}"
}

release() {
    local app=$1 dockerfile config_version version level=patch changes=()
    local old old_packages new image name old_version new_version major minor patch index

    config_version=$(git show "${base}:${app}/config.yaml" | app_version)
    [[ -n "${config_version}" ]] || {
        echo "${app}: could not read the version" >&2
        return 1
    }
    # Leave a version that was already raised alone
    [[ "$(app_version < "${app}/config.yaml")" == "${config_version}" ]] || return 0

    dockerfile=$(git show "${base}:${app}/Dockerfile")
    old_packages=$(packages <<< "${dockerfile}")
    mapfile -t old < <(images <<< "${dockerfile}")
    mapfile -t new < <(images < "${app}/Dockerfile")
    [[ ${#new[@]} -gt 0 && ${#new[@]} -eq ${#old[@]} ]] || {
        echo "${app}: the images are too different to compare" >&2
        return 1
    }

    for index in "${!new[@]}"; do
        read -r image name <<< "${new[index]}"
        [[ "${image}" != "${old[index]%% *}" ]] || continue
        [[ "${image%:*}" == "$(cut -d ' ' -f 1 <<< "${old[index]}" | sed 's/:[^:]*$//')" ]] || {
            echo "${app}: ${image} replaces another image" >&2
            return 1
        }
        old_version=$(tag_version "${old[index]%% *}")
        new_version=$(tag_version "${image}")
        if [[ "$(cut -d . -f 1,2 <<< "${old_version}")" != "$(cut -d . -f 1,2 <<< "${new_version}")" ]]; then
            level=minor
        fi
        if [[ -n "${name}" ]]; then
            changes+=("- ⬆️ Update ${name} to version ${new_version} ${credit}")
        else
            changes+=("- ⬆️ Update ${image%:*} Docker tag to v${new_version} ${credit}")
        fi
    done
    while read -r name; do
        # Skip packages that did not change or are new
        if ! grep -qxF "${name}" <<< "${old_packages}" \
            && grep -qF "${name%%>=*}>=" <<< "${old_packages}"; then
            changes+=("- ⬆️ Update ${name%%>=*} to version ${name#*>=} to fix security issues ${credit}")
        fi
    done < <(packages < "${app}/Dockerfile")
    [[ ${#changes[@]} -gt 0 ]] || return 0

    IFS=. read -r major minor patch <<< "${config_version}"
    if [[ "${level}" == minor ]]; then
        version="${major}.$((minor + 1)).0"
    else
        version="${major}.${minor}.$((patch + 1))"
    fi

    sed -i "s/^version: .*/version: \"${version}\"/" "${app}/config.yaml"
    {
        # Home Assistant recognizes "# <version>" and then only shows what is new
        printf '# %s (%s)\n\n' "${version}" "$(date -u +%F)"
        # shellcheck disable=SC1112 # the quote is meant to be typographic
        printf '## What’s changed\n\n## ⬆️ Dependency updates\n\n'
        printf '%s\n' "${changes[@]}"
        echo
        cat "${app}/CHANGELOG.md"
    } > "${app}/CHANGELOG.md.new"
    mv "${app}/CHANGELOG.md.new" "${app}/CHANGELOG.md"

    echo "$(sed -nE 's/^name: (.*)$/\1/p' "${app}/config.yaml") app ${version}"
}

for config in */config.yaml; do
    app=${config%/*}
    # A new app has nothing to compare with
    git cat-file -e "${base}:${config}" 2> /dev/null || continue
    release "${app}"
done
