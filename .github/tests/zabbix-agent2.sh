#!/usr/bin/env bash
# Start the app with a fake Supervisor and query the agent like Zabbix does.
# Usage: zabbix-agent2.sh <app image> [loaded AppArmor profile]
set -euo pipefail

image=$1
scripts=$(cd "$(dirname "$0")" && pwd)
profile=${2:-}
tools="${scripts}/../tools"
options=()
[[ -z "${profile}" ]] || options=(--security-opt "apparmor=${profile}")
psk=$(openssl rand -hex 32)
app_options=$(jq --null-input --arg psk "${psk}" '{
    server: "0.0.0.0/0",
    hostname: "smoke",
    tlspsk_identity: "smoke",
    tlspsk_secret: $psk,
    debug_level: 3,
    allow_remote_commands: false
}')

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
        "${zabbix_image}" -c "
        printf %s \"\${PSK}\" > /tmp/psk
        zabbix_get -s smoke-app -k '$1' --tls-connect psk \
            --tls-psk-identity smoke --tls-psk-file /tmp/psk"
}

# The versions of these images are in .github/tools/Dockerfile
python_image=$(docker build --quiet --target python "${tools}")
zabbix_image=$(docker build --quiet --target zabbix "${tools}")

docker network create smoke > /dev/null
docker run --detach --name smoke-supervisor --network smoke \
    --network-alias supervisor --env OPTIONS="${app_options}" \
    --volume "${scripts}/fake-supervisor.py:/fake-supervisor.py:ro" \
    "${python_image}" python -u /fake-supervisor.py > /dev/null
until grep -q ready <<< "$(docker logs smoke-supervisor 2>&1)"; do sleep 1; done
docker run --detach --name smoke-app --network smoke \
    --env SUPERVISOR_TOKEN=token "${options[@]}" "${image}" > /dev/null

fail() {
    echo "$1" >&2
    exit 1
}

for _ in {1..20}; do
    info=$(get homeassistant.info 2>&1) || true
    if jq -e '.core.online == 1 and .apps[0].down == 1' <<< "${info}" > /dev/null 2>&1; then
        break
    fi
    info="No valid answer from the agent: ${info}"
    sleep 2
done
[[ "${info}" != "No valid"* ]] || fail "${info}"
echo "Agent $(get agent.version) reports: ${info}"

# A selection of what the Linux template uses
for item in agent.ping kernel.maxfiles kernel.maxproc net.if.discovery \
    proc.num system.boottime system.cpu.discovery 'system.cpu.load[all,avg1]' \
    system.hostname system.localtime system.sw.arch system.sw.os \
    system.uname system.uptime system.users.num \
    'vfs.file.cksum[/etc/passwd,sha256]' 'vfs.file.contents[/proc/meminfo]' \
    vfs.fs.get vm.memory.size; do
    # The agent starts collecting CPU data after the first request
    for _ in {1..5}; do
        value=$(get "${item}" 2>&1) || true
        [[ -z "${value}" || "${value}" == *ZBX_NOTSUPPORTED* ]] || continue 2
        sleep 1
    done
    fail "${item} has no value: ${value}"
done
echo "All items have a value"

if [[ -n "${profile}" ]]; then
    # shellcheck disable=SC2016 # expanded in the container
    confined=$(docker exec smoke-app sh -c \
        'cat "/proc/$(pgrep -o -x zabbix_agent2)/attr/current"')
    [[ "${confined}" == "${profile}//agent (enforce)" ]] \
        || fail "The agent runs with profile: ${confined}"
    echo "The agent runs with profile: ${confined}"

    # check-apparmor-log.sh expects this write in the log
    ! docker run --rm --security-opt "apparmor=${profile}//agent" \
        --entrypoint /bin/busybox "${image}" touch /etc/not-allowed 2> /dev/null \
        || fail "The profile allows the agent to write to /etc"
fi

docker stop --time 20 smoke-app > /dev/null
status=$(docker inspect --format '{{.State.ExitCode}}' smoke-app)
[[ "${status}" -eq 0 ]] || fail "The app stopped with exit code ${status}"
