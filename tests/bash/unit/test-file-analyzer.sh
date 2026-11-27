#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/utils/validation.sh"
source "$REPO_ROOT/bash/utils/formatting.sh"
source "$REPO_ROOT/bash/utils/errors.sh"

fixture="$(mktemp -d)"
test_pid="$BASHPID"
trap 'if [[ "$BASHPID" == "$test_pid" ]]; then rm -rf -- "$fixture"; fi' EXIT
scan_log="$fixture/scan.log"
TEST_FILES=()

for size in $(seq 1 11); do
    file="$fixture/file-$size"
    truncate -s "$size" "$file"
    TEST_FILES+=("$file")
done
large_file="$fixture/large-last"
truncate -s 1000 "$large_file"
TEST_FILES+=("$large_file")
ln -s "$large_file" "$fixture/ignored-link"

source "$REPO_ROOT/bash/os/file_analyzer.sh"

dc_os_file_analyzer_enumerate() {
    local file
    for file in "${TEST_FILES[@]}"; do
        printf '%s\0' "$file"
        printf '%s\n' "$file" >> "$scan_log"
    done
}

dc_os_file_analyzer_find_links() {
    printf '%s\0' "$fixture/ignored-link"
}

source "$REPO_ROOT/bash/modules/file_analyzer.sh"

results="$(dc_file_analyzer_get "$fixture")" || exit 1
[[ "$(wc -l < "$scan_log" | tr -d ' ')" == 12 ]] || {
    printf 'The traversal stopped before visiting every file.\n' >&2
    exit 1
}

file_rows="$(grep $'^FILE\t' <<<"$results")"
[[ "$(printf '%s\n' "$file_rows" | wc -l | tr -d ' ')" == 10 ]] || {
    printf 'Expected exactly ten selected files.\n' >&2
    exit 1
}
grep -Fq $'FILE\t1000\tlarge-last\t' <<<"$file_rows" || {
    printf 'Largest file emitted last was omitted.\n' >&2
    exit 1
}
grep -Fq $'FILE\t11\tfile-11\t' <<<"$file_rows" || {
    printf 'Second largest file was not selected.\n' >&2
    exit 1
}
! grep -Fq $'\tfile-1\t' <<<"$file_rows" || {
    printf 'A file outside the ten largest was selected.\n' >&2
    exit 1
}
grep -Fq $'META\tpartial\t1\t0' <<<"$results" || {
    printf 'Omitted symlink did not produce partial status.\n' >&2
    exit 1
}

TEST_FILES=("${TEST_FILES[@]:0:5}")
small_results="$(dc_file_analyzer_get "$fixture")" || exit 1
[[ "$(grep -c $'^FILE\t' <<<"$small_results")" == 5 ]] || {
    printf 'A scan with fewer than ten files did not return every file.\n' >&2
    exit 1
}

TEST_FILES=()
dc_os_file_analyzer_find_links() { :; }
empty_results="$(dc_file_analyzer_get "$fixture")" || exit 1
grep -Fq $'META\tempty\t0\t0' <<<"$empty_results" || {
    printf 'An empty scan was not distinguished from a failure.\n' >&2
    exit 1
}

invalid_results="$(dc_file_analyzer_get "$fixture/missing")" || exit 1
grep -Fq $'META\tfailed\t0\t1' <<<"$invalid_results" || {
    printf 'An invalid scan path was not rejected.\n' >&2
    exit 1
}

TEST_FILES=("$fixture/missing-file")
error_results="$(dc_file_analyzer_get "$fixture")" || exit 1
grep -Fq $'META\tpartial\t0\t1' <<<"$error_results" || {
    printf 'A file disappearing during the scan was not reported as partial.\n' >&2
    exit 1
}

hidden_file="$fixture/.hidden"
truncate -s 1500 "$hidden_file"
truncate -s 100 "$fixture/file-1"
truncate -s 1000 "$large_file"
unset -f dc_os_file_analyzer_enumerate dc_os_file_analyzer_find_links
source "$REPO_ROOT/bash/os/file_analyzer.sh"
actual_results="$(dc_file_analyzer_get "$fixture")" || exit 1
grep -Fq $'FILE\t1500\t.hidden\t' <<<"$actual_results" || {
    printf 'The native traversal did not include a hidden file.\n' >&2
    exit 1
}
grep -Fq $'META\tpartial\t1\t' <<<"$actual_results" || {
    printf 'The native traversal did not count the symbolic link.\n' >&2
    exit 1
}

printf 'File analyzer traversal fixtures passed.\n'
