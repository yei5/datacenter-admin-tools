#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/utils/formatting.sh"
source "$REPO_ROOT/bash/utils/errors.sh"

dc_os_users_read() {
    printf 'alice\tknown\t0\n'
    printf 'bob\tnever\t\n'
    printf 'carol\tunavailable\t\n'
    printf 'dave\tunavailable\t\n'
}

source "$REPO_ROOT/bash/modules/users.sh"

results="$(dc_users_get)" || exit 1
expected_count=4
actual_count="$(printf '%s\n' "$results" | wc -l | tr -d ' ')"
[[ "$actual_count" == "$expected_count" ]] || {
    printf 'Expected %s users, got %s\n' "$expected_count" "$actual_count" >&2
    exit 1
}

grep -Fq $'alice\tknown\t1970-01-01T00:00:00Z' <<<"$results" || {
    printf 'Known login was not normalized to UTC.\n' >&2
    exit 1
}
grep -Fq $'bob\tnever\t' <<<"$results" || {
    printf 'Never-login state was not preserved.\n' >&2
    exit 1
}
grep -Fq $'carol\tunavailable\t' <<<"$results" || {
    printf 'Unavailable login state was not preserved.\n' >&2
    exit 1
}
grep -Fq $'dave\tunavailable\t' <<<"$results" || {
    printf 'A failed account read suppressed another account.\n' >&2
    exit 1
}

printf 'Users module fixtures passed.\n'
