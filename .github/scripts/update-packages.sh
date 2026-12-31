#!/usr/bin/env bash
# Raise the minimum version of Alpine packages that got a security fix. Apps ask
# for "<package>>=<version>" in their Dockerfile. Prints what changed as Markdown.
# Usage: update-packages.sh
set -euo pipefail

# Runs in the base image of the app, with "<package>>=<version>" as arguments.
# Prints "<package> <old version> <new version> <CVEs>" for each security update.
# shellcheck disable=SC2016 # expanded in the container
check='
    set -euo pipefail
    release=$(cut -d . -f 1,2 /etc/alpine-release)
    for repository in main community; do
        curl --fail --silent --show-error --location --retry 3 \
            "https://secdb.alpinelinux.org/v${release}/${repository}.json"
    done > /tmp/secdb.json
    apk update --quiet
    for constraint in "$@"; do
        package=${constraint%%>=*}
        old=${constraint#*>=}
        # For example: pcre2-10.49-r0 x86_64 {pcre2} (BSD-3-Clause)
        read -r new _ origin _ <<< "$(apk list --available "${package}" 2> /dev/null | head -n 1)" || true
        [[ -n "${origin:-}" ]] || { echo "Unknown package: ${package}" >&2; exit 1; }
        new=${new#"${package}-"}
        [[ "$(apk version --test "${old}" "${new}")" == "<" ]] || continue
        fixes=()
        while read -r fixed cves; do
            if [[ "$(apk version --test "${old}" "${fixed}")" == "<" \
                && "$(apk version --test "${fixed}" "${new}")" != ">" ]]; then
                fixes+=("${cves}")
            fi
        done < <(jq --raw-output --arg origin "${origin//[\{\}]/}" "
            .packages[].pkg | select(.name == \$origin) | .secfixes
            | to_entries[] | select(.key != \"0\") | \"\(.key) \(.value | join(\" \"))\"
        " /tmp/secdb.json)
        [[ ${#fixes[@]} -eq 0 ]] || echo "${package} ${old} ${new} ${fixes[*]}"
    done
'

for dockerfile in */Dockerfile; do
    mapfile -t constraints < <(grep -oE '"[a-z0-9._+-]+>=[^"]+"' "${dockerfile}" | tr -d '"')
    [[ ${#constraints[@]} -gt 0 ]] || continue

    image=$(awk '$1 == "FROM" { image = ($2 ~ /^--/ ? $3 : $2) } END { print image }' "${dockerfile}")
    updates=$(docker run --rm --entrypoint bash "${image}" -c "${check}" check "${constraints[@]}")
    [[ -n "${updates}" ]] || continue

    while read -r package old new cves; do
        sed -i "s/\"${package}>=${old}\"/\"${package}>=${new}\"/" "${dockerfile}"
        echo "- \`${dockerfile%/*}\`: ${package} ${old} → ${new} (${cves// /, })"
    done <<< "${updates}"
done
