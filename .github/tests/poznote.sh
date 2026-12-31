#!/usr/bin/env bash
# Start the app with a fake Supervisor and use Poznote through its API.
# Usage: poznote.sh <app image> [loaded AppArmor profile]
set -euo pipefail

image=$1
scripts=$(cd "$(dirname "$0")" && pwd)
profile=${2:-}
options=()
[[ -z "${profile}" ]] || options=(--security-opt "apparmor=${profile}")
password=$(openssl rand -hex 16)
certificates=$(mktemp -d)
# Test cases, which run at the same time
cases=(http https invalid)

# shellcheck disable=SC2329 # used by the trap below
cleanup() {
    status=$?
    for name in "${cases[@]}"; do
        if [[ ${status} -ne 0 ]]; then
            echo "== Log of ${name}"
            docker logs "poznote-${name}" 2>&1 || true
        fi
        docker rm --force --volumes "poznote-${name}" "poznote-supervisor-${name}" \
            > /dev/null 2>&1 || true
        docker network rm "poznote-${name}" > /dev/null 2>&1 || true
    done
    rm -rf "${certificates}"
    exit "${status}"
}
trap cleanup EXIT

fail() {
    echo "$1" >&2
    exit 1
}

# Start the app in a network of its own: start <case> <options as JSON>
start() {
    local name=$1
    docker network create "poznote-${name}" > /dev/null
    docker run --detach --name "poznote-supervisor-${name}" \
        --network "poznote-${name}" --network-alias supervisor --env OPTIONS="$2" \
        --volume "${scripts}/fake-supervisor.py:/fake-supervisor.py:ro" \
        "${python_image}" python -u /fake-supervisor.py > /dev/null
    until grep -q ready <<< "$(docker logs "poznote-supervisor-${name}" 2>&1)"; do sleep 1; done
    docker run --detach --name "poznote-${name}" --network "poznote-${name}" \
        --env SUPERVISOR_TOKEN=token --volume /data \
        --volume "${certificates}:/ssl:ro" "${options[@]}" "${image}" > /dev/null
}

# Call Poznote from its own container: request <case> <path> [curl options]
request() {
    local name=$1 path=$2 scheme=http
    shift 2
    [[ "${name}" != https ]] || scheme=https
    docker exec "poznote-${name}" curl --silent --show-error --insecure --max-time 20 \
        "$@" "${scheme}://localhost:8040${path}"
}

wait_for() {
    for _ in {1..60}; do
        ! request "$1" /api/health --fail > /dev/null 2>&1 || return 0
        sleep 1
    done
    fail "Poznote does not respond (${1})"
}

# Print the HTTP status of the API for a password
login() {
    request "$1" /api/v1/notes --user "admin_change_me:$2" --header "X-User-ID: 1" \
        --output /dev/null --write-out '%{http_code}'
}

# The version of this image is in .github/tools/Dockerfile
python_image=$(docker build --quiet --target python "${scripts}/../tools")

openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=example.com \
    -keyout "${certificates}/privkey.pem" -out "${certificates}/fullchain.pem" 2> /dev/null

app_options=$(jq --null-input --arg password "${password}" '{
    admin_password: $password,
    ssl: false,
    certfile: "fullchain.pem",
    keyfile: "privkey.pem"
}')
start http "${app_options}" &
start https "$(jq '.ssl = true' <<< "${app_options}")" &
start invalid "$(jq '.admin_password = "short"' <<< "${app_options}")" &
wait

wait_for http
wait_for https
for name in http https; do
    [[ "$(login "${name}" admin)" == 401 ]] || fail "The default password works (${name})"
    [[ "$(login "${name}" "${password}")" == 200 ]] || fail "The password does not work (${name})"
done
echo "Only the password from the options works"

page=$(request http /login.php)
[[ "${page}" == *"<form"* ]] || fail "No login page"
created=$(request http /api/v1/notes --user "admin_change_me:${password}" \
    --header "X-User-ID: 1" --header "Content-Type: application/json" \
    --data '{"heading": "Smoke test", "content": "Still here", "type": "markdown"}')
id=$(jq -er '.note.id // .id' <<< "${created}") || fail "Could not create a note: ${created}"

# A second container with the same processes, because only the user that runs them
# can read their environment. nginx and PHP-FPM overwrite most of theirs, so look
# for PATH in all of them together to know that reading works.
# shellcheck disable=SC2016 # expanded in the container
docker run --rm --pid container:poznote-http --user www-data \
    --security-opt apparmor=unconfined --entrypoint bash "${image}" -euc '
    pids=$(pgrep -x nginx; pgrep -x php-fpm85; pgrep -x php85)
    [[ $(wc -w <<< "${pids}") -ge 6 ]]
    environment=$(for pid in ${pids}; do tr "\0" "\n" < "/proc/${pid}/environ"; done)
    [[ "${environment}" == *PATH=* && "${environment}" != *TOKEN* ]]
' || fail "A process is missing, runs as another user or has the token for the Supervisor"
echo "All processes run as an unprivileged user, without the token"

# An export runs in the background, in a process that PHP starts with a shell
session=(--cookie /tmp/cookies --cookie-jar /tmp/cookies)
page=$(request http /login.php "${session[@]}")
[[ "${page}" =~ name=\"csrf_token\"\ value=\"([^\"]+)\" ]] || fail "No token in the login form"
request http /login.php "${session[@]}" --output /dev/null \
    --data-urlencode "csrf_token=${BASH_REMATCH[1]}" \
    --data-urlencode "username=admin_change_me" --data-urlencode "password=${password}"
page=$(request http /backup_export.php "${session[@]}")
[[ "${page}" =~ csrfToken[^0-9a-f]+([0-9a-f]{64}) ]] || fail "Could not sign in"
token=${BASH_REMATCH[1]}
job=$(request http '/api_backup_job.php?action=start' "${session[@]}" --data "csrf_token=${token}")
for _ in {1..20}; do
    [[ "$(jq -r .job.status <<< "${job}")" =~ ^(queued|running)$ ]] || break
    sleep 1
    job=$(request http '/api_backup_job.php?action=status' "${session[@]}")
done
[[ "$(jq -r .job.status <<< "${job}")" == "done" ]] || fail "The export failed: ${job}"
echo "An export in the background works"

[[ "$(docker logs poznote-http 2>&1)" != *"${password}"* ]] || fail "The password is in the log"

if [[ -n "${profile}" ]]; then
    # shellcheck disable=SC2016 # expanded in the container
    confined=$(docker exec poznote-http sh -c '
        for pid in $(pgrep -x nginx; pgrep -x php-fpm85; pgrep -x php85); do
            cat "/proc/${pid}/attr/current"
        done | sort -u')
    [[ "${confined}" == "${profile}//server (enforce)" ]] \
        || fail "The processes run with profile: ${confined}"
    echo "The processes run with profile: ${confined}"

    # check-apparmor-log.sh expects this write in the log
    ! docker run --rm --security-opt "apparmor=${profile}//server" \
        --entrypoint /bin/busybox "${image}" touch /etc/not-allowed 2> /dev/null \
        || fail "The profile allows Poznote to write to /etc"
fi

for name in http https; do
    # Run it now, because Docker waits 30 seconds for the first time
    docker exec "poznote-${name}" /usr/lib/poznote/healthcheck \
        || fail "The health check fails (${name})"
done
echo "The health check works"

docker stop --time 20 poznote-http > /dev/null
status=$(docker inspect --format '{{.State.ExitCode}}' poznote-http)
[[ "${status}" -eq 0 ]] || fail "The app stopped with exit code ${status}"
docker start poznote-http > /dev/null
wait_for http
note=$(request http "/api/v1/notes/${id}" --user "admin_change_me:${password}" --header "X-User-ID: 1")
[[ "${note}" == *"Still here"* ]] || fail "The note is gone after a restart: ${note}"
echo "The note is still there after a restart"

status=$(timeout 60 docker wait poznote-invalid) || fail "The app accepts a short password"
[[ "${status}" -ne 0 ]] || fail "The app stops without an error after a wrong option"
grep -q "at least 8 characters" <<< "$(docker logs poznote-invalid 2>&1)" \
    || fail "No clear message about the wrong option"
echo "A wrong option stops the app with a clear message"

docker exec poznote-https sh -c 'kill -9 "$(pgrep -o -x php-fpm85)"'
status=$(timeout 60 docker wait poznote-https) || fail "The app keeps running without PHP"
[[ "${status}" -eq 137 ]] || fail "Exit code ${status} after a failure of PHP"
echo "A failure of PHP stops the app"
