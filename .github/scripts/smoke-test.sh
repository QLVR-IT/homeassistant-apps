#!/usr/bin/env bash
# Start the app with a fake Supervisor and query the agent like Zabbix does.
# Usage: smoke-test.sh <app image>
set -euo pipefail

image=$1
psk=$(openssl rand -hex 32)
scripts=$(cd "$(dirname "$0")" && pwd)

# shellcheck disable=SC2329 # used by the trap below
cleanup() {
    status=$?
    [[ ${status} -eq 0 ]] || docker logs smoke-app || true
    docker rm --force smoke-app smoke-supervisor > /dev/null 2>&1 || true
    docker network rm smoke > /dev/null 2>&1 || true
    exit "${status}"
}
trap cleanup EXIT

get() {
    docker run --rm --network smoke --env PSK="${psk}" --entrypoint sh \
        zabbix/zabbix-server-pgsql:alpine-8.0-latest -c "
        printf %s \"\${PSK}\" > /tmp/psk
        zabbix_get -s smoke-app -k '$1' --tls-connect psk \
            --tls-psk-identity smoke --tls-psk-file /tmp/psk"
}

docker network create smoke > /dev/null
docker run --detach --name smoke-supervisor --network smoke \
    --network-alias supervisor --env PSK="${psk}" \
    --volume "${scripts}/fake-supervisor.py:/fake-supervisor.py:ro" \
    python:3-alpine python -u /fake-supervisor.py > /dev/null
until grep -q ready <<< "$(docker logs smoke-supervisor 2>&1)"; do sleep 1; done
docker run --detach --name smoke-app --network smoke \
    --env SUPERVISOR_TOKEN=token "${image}" > /dev/null

for _ in {1..20}; do
    info=$(get homeassistant.info 2>&1) || true
    if jq -e '.core.online == 1 and .apps[0].down == 1' <<< "${info}" > /dev/null 2>&1; then
        echo "Agent $(get agent.version) reports: ${info}"
        exit 0
    fi
    sleep 2
done
echo "No valid answer from the agent: ${info}" >&2
exit 1
