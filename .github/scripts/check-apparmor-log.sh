#!/usr/bin/env bash
# Check that AppArmor blocked only the write to /etc/not-allowed, which the test
# of an app does on purpose to prove that its profile works.
# Usage: check-apparmor-log.sh <profile>
set -euo pipefail

sleep 1
log=$(sudo journalctl --boot --output cat _TRANSPORT=audit + _TRANSPORT=kernel)
denied=$(grep "apparmor=\"DENIED\".*\"$1[\"/]" <<< "${log}" || true)

if unexpected=$(grep -v 'name="/etc/not-allowed"' <<< "${denied}" | grep .); then
    echo "Blocked during the test: ${unexpected}" >&2
    exit 1
fi
[[ -n "${denied}" ]] || {
    echo "The forbidden write is not in the log" >&2
    exit 1
}
echo "Only the forbidden write was blocked"
