dc_os_file_analyzer_enumerate() {
    find -P "$1" -type f -print0
}

dc_os_file_analyzer_find_links() {
    find -P "$1" -type l -print0
}

dc_os_file_analyzer_read() (
    set -o pipefail

    local root="${1:-}"
    local temp_dir
    local files
    local links
    local errors_file
    local candidates
    local top
    local file
    local size
    local encoded
    local sorted_size
    local error_count=0
    local omitted_count=0
    local status

    temp_dir="$(mktemp -d)" || {
        printf 'META\tfailed\t0\t1\n'
        return 0
    }
    trap 'rm -rf -- "$temp_dir"' EXIT
    files="$temp_dir/files"
    links="$temp_dir/links"
    errors_file="$temp_dir/errors"
    candidates="$temp_dir/candidates"
    top="$temp_dir/top"
    : > "$candidates"

    if ! dc_os_file_analyzer_find_links "$root" > "$links" 2>> "$errors_file"; then
        error_count=$((error_count + 1))
    fi
    while IFS= read -r -d '' file; do
        omitted_count=$((omitted_count + 1))
    done < "$links"

    if ! dc_os_file_analyzer_enumerate "$root" > "$files" 2>> "$errors_file"; then
        error_count=$((error_count + 1))
    fi
    while IFS= read -r -d '' file; do
        if ! size="$(stat -c '%s' -- "$file" 2>/dev/null)" || [[ ! "$size" =~ ^[0-9]+$ ]]; then
            error_count=$((error_count + 1))
            continue
        fi
        if ! encoded="$(printf '%s' "$file" | base64 -w 0)"; then
            error_count=$((error_count + 1))
            continue
        fi
        printf '%s\t%s\n' "$size" "$encoded" >> "$candidates"
    done < "$files"

    if ! LC_ALL=C sort -t $'\t' -k1,1nr "$candidates" | sed -n '1,10p' > "$top"; then
        error_count=$((error_count + 1))
    fi

    if ((error_count > 0 || omitted_count > 0)); then
        status=partial
    elif [[ ! -s "$top" ]]; then
        status=empty
    else
        status=complete
    fi

    printf 'META\t%s\t%d\t%d\n' "$status" "$omitted_count" "$error_count"
    while IFS=$'\t' read -r sorted_size encoded; do
        [[ -n "$encoded" ]] || continue
        printf 'FILE\t%s\t%s\n' "$sorted_size" "$encoded"
    done < "$top"
)
