#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/utils/formatting.sh"
source "$REPO_ROOT/bash/utils/errors.sh"

dc_os_storage_read() {
    printf '/dev/sda1\t1000\t600\tcomplete\n'
    printf '/dev/sdb\t2000\t\tunavailable\n'
    printf '/dev/sdc\tbad\t0\tunavailable\n'
}

source "$REPO_ROOT/bash/modules/storage.sh"

results="$(dc_storage_get)" || exit 1
[[ "$(printf '%s\n' "$results" | wc -l | tr -d ' ')" == 3 ]] || {
    printf 'Storage results were lost.\n' >&2
    exit 1
}
grep -Fq $'/dev/sda1\t1000\t600\tcomplete' <<<"$results" || {
    printf 'Mounted filesystem bytes were not preserved.\n' >&2
    exit 1
}
grep -Fq $'/dev/sdb\t2000\t\tunavailable' <<<"$results" || {
    printf 'Device without a volume did not retain known capacity.\n' >&2
    exit 1
}
grep -Fq $'/dev/sdc\t\t\tunavailable' <<<"$results" || {
    printf 'Invalid capacity was not marked unavailable.\n' >&2
    exit 1
}

printf 'Storage module fixtures passed.\n'
