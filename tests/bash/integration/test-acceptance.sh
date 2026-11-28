#!/usr/bin/env bash

set -o pipefail

TEST_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_files=(
    "$TEST_ROOT/unit/test-users.sh"
    "$TEST_ROOT/unit/test-storage.sh"
    "$TEST_ROOT/unit/test-file-analyzer.sh"
    "$TEST_ROOT/unit/test-memory.sh"
    "$TEST_ROOT/unit/test-backup.sh"
    "$TEST_ROOT/unit/test-usb-validation.sh"
    "$TEST_ROOT/integration/test-menu.sh"
)

for test_file in "${test_files[@]}"; do
    bash "$test_file" || exit 1
done

usb_probe="$(bash "$TEST_ROOT/integration/test-usb-detection.sh")" || exit 1
printf '%s\n' "$usb_probe"
if [[ "$usb_probe" == *'mounted_volume=1'* ]]; then
    printf 'F05 physical acceptance BLOCKED: a real-device write was not authorized.\n'
else
    printf 'F05 physical acceptance BLOCKED: the verified USB volume is not mounted.\n'
fi

printf 'Linux acceptance fixtures passed; physical F05 acceptance remains blocked.\n'
