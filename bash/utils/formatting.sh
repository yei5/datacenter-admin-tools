dc_format_bytes() {
    local value="${1:-}"
    [[ "$value" =~ ^[0-9]+$ ]] || return 1
    printf '%s' "$value"
}

dc_format_percent() {
    local value="${1:-}"
    LC_ALL=C awk -v value="$value" 'BEGIN {
        if (value !~ /^[0-9]+([.][0-9]+)?$/) exit 1
        printf "%.2f", value
    }'
}

dc_format_utc_epoch() {
    local epoch="${1:-}"
    [[ "$epoch" =~ ^[0-9]+$ ]] || return 1
    date -u -d "@$epoch" '+%Y-%m-%dT%H:%M:%SZ'
}

dc_print_status() {
    local status="${1:-failed}"
    local message="${2:-Operación sin detalles.}"
    printf '[%s] %s\n' "$status" "$message"
}
