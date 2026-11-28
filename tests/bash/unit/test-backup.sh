#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/utils/validation.sh"
source "$REPO_ROOT/bash/utils/formatting.sh"
source "$REPO_ROOT/bash/utils/errors.sh"
source "$REPO_ROOT/bash/os/backup.sh"

USB_FIXTURE_MOUNT=
USB_FIXTURE_FREE=1048576

dc_os_backup_detect_usb() {
    printf 'USB\t/dev/sdz1\t/dev/sdz\t%s\t%s\n' "$USB_FIXTURE_FREE" "$USB_FIXTURE_MOUNT"
}

source "$REPO_ROOT/bash/modules/backup.sh"

fixture="$(mktemp -d)"
test_pid="$BASHPID"
trap 'if [[ "$BASHPID" == "$test_pid" ]]; then rm -rf -- "$fixture"; fi' EXIT
source_dir="$fixture/source"
destination="$fixture/destination"
mkdir -p -- "$source_dir/sub" "$destination"

special_name=$'comma,"quoted"\r\nline.txt'
unicode_name=$'\303\251,archivo.txt'
printf 'hidden data\n' > "$source_dir/.hidden"
printf 'same root\n' > "$source_dir/same.txt"
printf 'same nested\n' > "$source_dir/sub/same.txt"
printf 'special value\n' > "$source_dir/$special_name"
printf 'utf8 value\n' > "$source_dir/$unicode_name"
touch -d '@1700000000' -- "$source_dir/.hidden" "$source_dir/same.txt" \
    "$source_dir/sub/same.txt" "$source_dir/$special_name" "$source_dir/$unicode_name"
USB_FIXTURE_MOUNT="$fixture"

result="$(dc_backup_execute "$source_dir" "$destination" 2>"$fixture/stderr")" || {
    printf 'Backup returned an unexpected process failure.\n' >&2
    exit 1
}
meta="$(grep -F $'META\t' <<<"$result" | head -n 1)"
[[ "$meta" == $'META\tcomplete\t5\t0\t0\t'* ]] || {
    printf 'Expected complete five-file backup; got %s\n' "$meta" >&2
    exit 1
}
[[ "$(grep -c $'^FILE\tcopied\t' <<<"$result")" == 5 ]] || {
    printf 'Per-file success results do not match the copied-file count.\n' >&2
    exit 1
}

for relative in '.hidden' 'same.txt' 'sub/same.txt' "$special_name" "$unicode_name"; do
    cmp -s -- "$source_dir/$relative" "$destination/$relative" || {
        printf 'Copied content differs for %q.\n' "$relative" >&2
        exit 1
    }
done

expected="$fixture/expected.csv"
printf 'relative_path,name,last_modified_utc\r\n' > "$expected"
printf '.hidden,.hidden,2023-11-14T22:13:20Z\r\n' >> "$expected"
printf '"comma,""quoted""\r\nline.txt","comma,""quoted""\r\nline.txt",2023-11-14T22:13:20Z\r\n' >> "$expected"
printf 'same.txt,same.txt,2023-11-14T22:13:20Z\r\n' >> "$expected"
printf 'sub/same.txt,same.txt,2023-11-14T22:13:20Z\r\n' >> "$expected"
printf '"\303\251,archivo.txt","\303\251,archivo.txt",2023-11-14T22:13:20Z\r\n' >> "$expected"
cmp -s -- "$expected" "$destination/catalog.csv" || {
    printf 'Catalog bytes, field order, UTF-8, UTC, or RFC 4180 escaping differ.\n' >&2
    exit 1
}

conflict_destination="$fixture/conflict"
mkdir -p -- "$conflict_destination"
printf 'preserve this\n' > "$conflict_destination/same.txt"
before="$(find "$conflict_destination" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort)"
conflict_result="$(dc_backup_execute "$source_dir" "$conflict_destination" 2>"$fixture/stderr")"
grep -Fq $'META\tfailed\t0\t' <<<"$conflict_result" || {
    printf 'Existing-file conflict did not fail before copying.\n' >&2
    exit 1
}
[[ "$(cat "$conflict_destination/same.txt")" == 'preserve this' ]] || {
    printf 'Conflict handling changed an existing destination file.\n' >&2
    exit 1
}
after="$(find "$conflict_destination" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort)"
[[ "$before" == "$after" ]] || {
    printf 'Conflict handling created additional destination files.\n' >&2
    exit 1
}

nested_destination="$source_dir/nested"
mkdir -p -- "$nested_destination"
nested_result="$(dc_backup_execute "$source_dir" "$nested_destination" 2>"$fixture/stderr")"
grep -Fq $'META\tfailed\t0\t' <<<"$nested_result" || {
    printf 'Destination inside source was not rejected.\n' >&2
    exit 1
}
[[ "$(find "$nested_destination" -mindepth 1 -print -quit)" == '' ]] || {
    printf 'Nested destination was modified.\n' >&2
    exit 1
}

missing_result="$(dc_backup_execute "$fixture/missing" "$destination" 2>"$fixture/stderr")"
grep -Fq $'META\tfailed\t0\t' <<<"$missing_result" || {
    printf 'Missing source directory was not rejected.\n' >&2
    exit 1
}
missing_destination_result="$(dc_backup_execute "$source_dir" "$fixture/missing-destination" 2>"$fixture/stderr")"
grep -Fq $'META\tfailed\t0\t' <<<"$missing_destination_result" || {
    printf 'Missing destination directory was not rejected.\n' >&2
    exit 1
}

space_destination="$fixture/low-space"
mkdir -p -- "$space_destination"
USB_FIXTURE_FREE=1
space_result="$(dc_backup_execute "$source_dir" "$space_destination" 2>"$fixture/stderr")"
grep -Fq $'META\tfailed\t0\t' <<<"$space_result" || {
    printf 'Insufficient free space was not rejected before copying.\n' >&2
    exit 1
}
[[ "$(find "$space_destination" -mindepth 1 -print -quit)" == '' ]] || {
    printf 'Insufficient-space check changed the destination.\n' >&2
    exit 1
}
USB_FIXTURE_FREE=1048576

ln -s -- "$source_dir/same.txt" "$source_dir/ignored-link"
partial_destination="$fixture/partial"
mkdir -p -- "$partial_destination"
partial_result="$(dc_backup_execute "$source_dir" "$partial_destination" 2>"$fixture/stderr")"
grep -Fq $'META\tpartial\t5\t0\t1\t' <<<"$partial_result" || {
    printf 'A skipped symbolic link did not produce a partial result.\n' >&2
    exit 1
}
[[ ! -e "$partial_destination/ignored-link" && -f "$partial_destination/catalog.csv" ]] || {
    printf 'Symlink was followed or partial catalog was omitted.\n' >&2
    exit 1
}

original_copy_function="$(declare -f dc_os_backup_copy)"
dc_os_backup_copy() {
    if [[ "${2##*/}" == same.txt ]]; then
        return 1
    fi
    command cp -p -- "$1" "$2"
}
write_destination="$fixture/write-failure"
mkdir -p -- "$write_destination"
write_result="$(dc_backup_execute "$source_dir" "$write_destination" 2>"$fixture/stderr")"
grep -Fq $'META\tpartial\t3\t2\t1\t' <<<"$write_result" || {
    printf 'Per-file write failures were not reported as partial.\n' >&2
    exit 1
}
[[ "$(grep -c $'^FILE\tcopied\t' <<<"$write_result")" == 3 &&
   "$(grep -c $'^FILE\tfailed\t' <<<"$write_result")" == 2 ]] || {
    printf 'Per-file write successes/errors were not returned.\n' >&2
    exit 1
}
eval "$original_copy_function"

dc_os_backup_publish_catalog() {
    return 1
}
catalog_failure_destination="$fixture/catalog-failure"
mkdir -p -- "$catalog_failure_destination"
catalog_result="$(dc_backup_execute "$source_dir" "$catalog_failure_destination" 2>"$fixture/stderr")"
grep -Fq $'META\tpartial\t5\t1\t1\t' <<<"$catalog_result" || {
    printf 'Catalog write failure was reported incorrectly: %s\n' "$catalog_result" >&2
    exit 1
}
[[ ! -e "$catalog_failure_destination/catalog.csv" ]] || {
    printf 'Failed catalog publication left a success-shaped catalog.\n' >&2
    exit 1
}

printf 'Backup module fixtures passed.\n'
