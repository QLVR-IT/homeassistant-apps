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
mcp_token=$(openssl rand -hex 32)
oidc_secret=$(openssl rand -hex 16)
certificates=$(mktemp -d)
# Test cases, which run at the same time
cases=(http https public invalid unprotected)

# shellcheck disable=SC2329 # used by the trap below
cleanup() {
    status=$?
    for name in "${cases[@]}"; do
        if [[ ${status} -ne 0 ]]; then
            echo "== Log of ${name}"
            docker logs "poznote-${name}" 2>&1 || true
        fi
        docker rm --force --volumes "poznote-${name}" "poznote-supervisor-${name}" \
            "poznote-oidc-${name}" \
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

# Call the MCP server by name, like an assistant: mcp <case> <method> <parameters as JSON> [curl options]
mcp() {
    local name=$1 body scheme=http
    [[ "${name}" != https ]] || scheme=https
    body=$(jq --null-input --arg method "$2" --argjson params "$3" \
        '{jsonrpc: "2.0", id: 1, method: $method, params: $params}')
    shift 3
    docker exec "poznote-${name}" curl --silent --show-error --insecure --max-time 20 \
        --header "Host: mcp.example.com" \
        --header "Content-Type: application/json" \
        --header "Accept: application/json, text/event-stream" \
        "$@" --data "${body}" "${scheme}://localhost:8045/mcp" | sed 's/^data: //; /^event: /d'
}

# Change a setting that administrators change in Poznote: configure <case> <key> <value>
configure() {
    docker exec --user www-data "poznote-$1" php -r '
        require "/var/www/html/config.php";
        require_once "/var/www/html/users/db_master.php";
        exit(setGlobalSetting($argv[1], $argv[2]) ? 0 : 1);' "$2" "$3"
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

# The versions of these images are in .github/tools/Dockerfile
python_image=$(docker build --quiet --target python "${scripts}/../tools")
oidc_image=$(docker build --quiet --target oidc "${scripts}/../tools")

openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=example.com \
    -keyout "${certificates}/privkey.pem" -out "${certificates}/fullchain.pem" 2> /dev/null

app_options=$(jq --null-input --arg password "${password}" '{
    admin_password: $password,
    ssl: false,
    certfile: "fullchain.pem",
    keyfile: "privkey.pem",
    mcp: false,
    mcp_scope: "write",
    oidc: false,
    oidc_only: false
}')
start http "${app_options}" &
start https "$(jq --arg token "${mcp_token}" --arg secret "${oidc_secret}" '. + {
    ssl: true, mcp: true, mcp_token: $token,
    oidc: true, oidc_client_id: "poznote", oidc_client_secret: $secret
}' <<< "${app_options}")" &
start public "$(jq '. + {
    mcp: true, mcp_public_url: "https://mcp.example.com/", mcp_scope: "read",
    oidc: true, oidc_client_id: "poznote", oidc_only: true
}' <<< "${app_options}")" &
start invalid "$(jq '.admin_password = "short"' <<< "${app_options}")" &
start unprotected "$(jq '.mcp = true' <<< "${app_options}")" &
wait

for name in http https public; do wait_for "${name}"; done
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
docker run --rm --pid container:poznote-https --user www-data \
    --security-opt apparmor=unconfined --entrypoint bash "${image}" -euc '
    pids=$(pgrep -x nginx; pgrep -x php-fpm85; pgrep -x php85; pgrep -x python3.12)
    [[ $(wc -w <<< "${pids}") -ge 6 ]]
    environment=$(for pid in ${pids}; do tr "\0" "\n" < "/proc/${pid}/environ"; done)
    [[ "${environment}" == *PATH=* && "${environment}" != *SUPERVISOR_TOKEN* \
        && "${environment}" != *HASSIO_TOKEN* ]]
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

# The MCP server
! docker exec poznote-http curl --silent http://localhost:8045/ \
    || fail "Something listens on the port of the MCP server while it is off"
for _ in {1..30}; do
    tools=$(mcp https tools/list '{}' --header "Authorization: Bearer ${mcp_token}")
    [[ "${tools}" != *'"tools"'* ]] || break
    sleep 1
done
names=$(jq -r '.result.tools[].name' <<< "${tools}") || fail "No tools from the MCP server: ${tools}"
grep -qx create_note <<< "${names}" || fail "The MCP server can't write"
! grep -qx empty_trash <<< "${names}" || fail "The MCP server ignores mcp_scope"
for header in "Authorization: Bearer wrong" "X-Nothing: true"; do
    status=$(mcp https tools/list '{}' --header "${header}" --output /dev/null --write-out '%{http_code}')
    [[ "${status}" == 401 ]] || fail "The MCP server answers ${status} without the right token"
done
mcp https tools/call '{"name": "create_note", "arguments": {"title": "MCP", "content": "From an assistant"}}' \
    --header "Authorization: Bearer ${mcp_token}" > /dev/null
found=$(request https "/api/v1/notes?search=assistant" --user "admin_change_me:${password}" --header "X-User-ID: 1")
[[ "${found}" == *'"MCP"'* ]] || fail "The note of the MCP server is missing: ${found}"
echo "The MCP server works, only with the token"

status=$(mcp public tools/list '{}' --output /dev/null --write-out '%{http_code}')
[[ "${status}" == 401 ]] || fail "The MCP server answers ${status} without signing in"
metadata=$(docker exec poznote-public curl --silent --header "Host: mcp.example.com" \
    http://localhost:8045/.well-known/oauth-protected-resource/mcp)
[[ "$(jq -r .resource <<< "${metadata}")" == https://mcp.example.com/mcp ]] \
    || fail "The MCP server does not offer signing in: ${metadata}"
echo "The MCP server offers signing in through Poznote"

# Signing in with OIDC
docker run --detach --name poznote-oidc-https --network poznote-https \
    --network-alias oidc.example.com --env JSON_CONFIG='{"interactiveLogin": false}' \
    "${oidc_image}" > /dev/null
for name in https public; do
    configure "${name}" oidc_issuer http://oidc.example.com:8080/default
    configure "${name}" oidc_auto_create_users 1
    configure "${name}" oidc_enabled 1
done
for _ in {1..30}; do
    ! docker exec poznote-https curl --silent --fail --output /dev/null \
        http://oidc.example.com:8080/default/.well-known/openid-configuration || break
    sleep 1
done
request https /oidc_login.php --location --cookie /tmp/oidc --cookie-jar /tmp/oidc --output /dev/null
account=$(request https /api/v1/users/me --cookie /tmp/oidc)
[[ "$(jq -r .id <<< "${account}")" == 2 ]] || fail "Could not sign in with OIDC: ${account}"
echo "Signing in with OIDC works"

[[ "$(request https /login.php)" == *'name="password"'* ]] || fail "The password form is gone"
page=$(request public /login.php)
[[ "${page}" == *oidc_login.php* && "${page}" != *'name="password"'* ]] \
    || fail "oidc_only does not hide the password form"

for secret in "${password}" "${mcp_token}" "${oidc_secret}"; do
    for name in http https; do
        [[ "$(docker logs "poznote-${name}" 2>&1)" != *"${secret}"* ]] || fail "A secret is in the log"
    done
done

if [[ -n "${profile}" ]]; then
    # shellcheck disable=SC2016 # expanded in the container
    confined=$(docker exec poznote-https sh -c '
        for pid in $(pgrep -x nginx; pgrep -x php-fpm85; pgrep -x php85; pgrep -x python3.12); do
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

for name in invalid unprotected; do
    status=$(timeout 60 docker wait "poznote-${name}") || fail "The app accepts a wrong option (${name})"
    [[ "${status}" -ne 0 ]] || fail "The app stops without an error after a wrong option (${name})"
done
grep -q "at least 8 characters" <<< "$(docker logs poznote-invalid 2>&1)" \
    || fail "No clear message about the wrong password"
grep -q "Set mcp_token or mcp_public_url" <<< "$(docker logs poznote-unprotected 2>&1)" \
    || fail "No clear message about the MCP server without protection"
echo "A wrong option stops the app with a clear message"

docker exec poznote-https sh -c 'kill -9 "$(pgrep -o -x php-fpm85)"'
status=$(timeout 60 docker wait poznote-https) || fail "The app keeps running without PHP"
[[ "${status}" -eq 137 ]] || fail "Exit code ${status} after a failure of PHP"
echo "A failure of PHP stops the app"
