#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/utils/formatting.sh"
source "$REPO_ROOT/bash/utils/errors.sh"

MEMORY_FIXTURE=
dc_os_memory_read() {
    printf '%s\n' "$MEMORY_FIXTURE"
}

source "$REPO_ROOT/bash/modules/memory.sh"

MEMORY_FIXTURE=$'1048576\t1000\t250\tcomplete'
known="$(dc_memory_get)"
grep -Fq $'META\tcomplete\t1048576\t1000\t250\t25.00' <<<"$known" || {
    printf 'Known memory values or percentage were incorrect.\n' >&2
    exit 1
}

MEMORY_FIXTURE=$'1048576\t0\t0\tcomplete'
without_swap="$(dc_memory_get)"
grep -Fq $'META\tcomplete\t1048576\t0\t0\tna' <<<"$without_swap" || {
    printf 'Zero-capacity swap was not represented as not applicable.\n' >&2
    exit 1
}

MEMORY_FIXTURE=$'-\t-\t-\tunavailable'
unavailable="$(dc_memory_get)"
grep -Fq $'META\tunavailable\t-\t-\t-\tna' <<<"$unavailable" || {
    printf 'Unavailable memory data was replaced with a value.\n' >&2
    exit 1
}

MEMORY_FIXTURE=$'1048576\t100\t150\tcomplete'
inconsistent="$(dc_memory_get)"
grep -Fq $'META\tpartial\t1048576\t100\t-\tna' <<<"$inconsistent" || {
    printf 'Inconsistent swap data was not rejected.\n' >&2
    exit 1
}

printf 'Memory module fixtures passed.\n'
