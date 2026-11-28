#!/usr/bin/env bash

set -o pipefail

printf 'Probe Linux: %s; Bash %s\n' "$(uname -sr)" "$BASH_VERSION"

if [[ -r /etc/passwd ]]; then
    printf 'local_accounts_source=available\n'
else
    printf 'local_accounts_source=unavailable\n'
fi

if command -v lastlog >/dev/null 2>&1 || command -v lastlog2 >/dev/null 2>&1; then
    printf 'login_history_source=available\n'
else
    printf 'login_history_source=unavailable; login state must not be inferred as never\n'
fi

for command_name in lsblk findmnt df; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        printf 'storage_source_%s=unavailable\n' "$command_name"
        continue
    fi
    printf 'storage_source_%s=available\n' "$command_name"
done

if command -v lsblk >/dev/null 2>&1; then
    if lsblk --json --output NAME,TYPE,TRAN,RM,FSTYPE,SIZE,MOUNTPOINTS >/dev/null 2>&1; then
        printf 'device_filesystem_inventory=available\n'
    else
        printf 'device_filesystem_inventory=unavailable\n'
    fi
fi
