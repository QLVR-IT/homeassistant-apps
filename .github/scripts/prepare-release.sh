#!/usr/bin/env bash
# Turn updated images in the Dockerfile into a new app version with a changelog.
# Prints the new version, or nothing when there is nothing to release.
# Usage: prepare-release.sh <app directory> <git ref to compare with> <pull request URL>
set -euo pipefail

app=$1
base=$2
pull_request=$3

# Read the tag of an image from the Dockerfile on stdin
tag() { sed -nE "s|^FROM $1:([^ @]+).*|\1|p"; }
app_version() { sed -nE 's/^version: "([0-9.]+)"$/\1/p'; }

old_dockerfile=$(git show "${base}:${app}/Dockerfile")
old_version=$(git show "${base}:${app}/config.yaml" | app_version)
new_version=$(app_version < "${app}/config.yaml")

# Leave a version that was already raised alone
[[ "${new_version}" == "${old_version}" ]] || exit 0

old_agent=$(tag zabbix/zabbix-agent2 <<< "${old_dockerfile}")
new_agent=$(tag zabbix/zabbix-agent2 < "${app}/Dockerfile")
old_image=$(tag ghcr.io/hassio-addons/base <<< "${old_dockerfile}")
new_image=$(tag ghcr.io/hassio-addons/base < "${app}/Dockerfile")

for value in "${old_version}" "${old_agent}" "${new_agent}" "${old_image}" "${new_image}"; do
    [[ -n "${value}" ]] || { echo "Could not read all versions" >&2; exit 1; }
done

author='@[dependabot[bot]](https://github.com/apps/dependabot)'
credit="${author} ([#${pull_request##*/}](${pull_request}))"
changes=()
if [[ "${new_agent}" != "${old_agent}" ]]; then
    changes+=("- ⬆️ Update Zabbix Agent 2 to version ${new_agent#alpine-} ${credit}")
fi
if [[ "${new_image}" != "${old_image}" ]]; then
    changes+=("- ⬆️ Update ghcr.io/hassio-addons/base Docker tag to v${new_image} ${credit}")
fi
[[ ${#changes[@]} -gt 0 ]] || exit 0

# A new minor or major base image is a minor release, anything else a patch
IFS=. read -r major minor patch <<< "${old_version}"
if [[ "${new_image%.*}" != "${old_image%.*}" ]]; then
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

echo "${version}"
