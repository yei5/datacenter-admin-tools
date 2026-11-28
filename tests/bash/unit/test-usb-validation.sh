#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/utils/validation.sh"
source "$REPO_ROOT/bash/utils/formatting.sh"
source "$REPO_ROOT/bash/utils/errors.sh"
source "$REPO_ROOT/bash/os/backup.sh"

USB_FIXTURE_MODE=missing
USB_FIXTURE_MOUNT=
USB_FIXTURE_FREE=1048576

dc_os_backup_detect_usb() {
    case "$USB_FIXTURE_MODE" in
        missing)
            return 1
            ;;
        ambiguous)
            printf 'USB\t/dev/sdz1\t/dev/sdz\t%s\t%s\n' "$USB_FIXTURE_FREE" "$USB_FIXTURE_MOUNT"
            printf 'USB\t/dev/sdy1\t/dev/sdy\t%s\t%s\n' "$USB_FIXTURE_FREE" "$USB_FIXTURE_MOUNT"
            ;;
        eligible)
            printf 'USB\t/dev/sdz1\t/dev/sdz\t%s\t%s\n' "$USB_FIXTURE_FREE" "$USB_FIXTURE_MOUNT"
            ;;
    esac
}

source "$REPO_ROOT/bash/modules/backup.sh"

fixture="$(mktemp -d)"
test_pid="$BASHPID"
trap 'if [[ "$BASHPID" == "$test_pid" ]]; then rm -rf -- "$fixture"; fi' EXIT
source_dir="$fixture/source"
destination="$fixture/destination"
mkdir -p -- "$source_dir" "$destination"
printf 'source\n' > "$source_dir/source.txt"
printf 'keep unchanged\n' > "$destination/existing.txt"
before="$(find "$destination" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort)"
USB_FIXTURE_MOUNT="$destination"

for mode in missing ambiguous; do
    USB_FIXTURE_MODE="$mode"
    result="$(dc_backup_execute "$source_dir" "$destination" 2>"$fixture/stderr")" || {
        printf 'Validation returned an unexpected process failure for %s metadata.\n' "$mode" >&2
        exit 1
    }
    grep -Fq $'META\tfailed\t0\t' <<<"$result" || {
        printf 'Invalid USB metadata was not rejected for mode %s.\n' "$mode" >&2
        exit 1
    }
    grep -Fq $'ERROR\t' <<<"$result" || {
        printf 'No understandable rejection message was returned for mode %s.\n' "$mode" >&2
        exit 1
    }
    grep -Eq $'^ERROR\t.*(USB|extraíble|disponible)' <<<"$result" || {
        printf 'The rejection message did not explain the USB identity problem.\n' >&2
        exit 1
    }
    after="$(find "$destination" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort)"
    [[ "$before" == "$after" ]] || {
        printf 'Rejected metadata changed destination entries for mode %s.\n' "$mode" >&2
        exit 1
    }
    [[ "$(cat "$destination/existing.txt")" == 'keep unchanged' ]] || {
        printf 'Rejected metadata modified an existing destination file.\n' >&2
        exit 1
    }
done

printf 'USB validation rejection fixtures passed.\n'
