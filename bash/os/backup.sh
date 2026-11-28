dc_os_backup_find_files() {
    find -P "$1" -type f -print0
}

dc_os_backup_find_directories() {
    find -P "$1" -mindepth 1 -type d -print0
}

dc_os_backup_find_links() {
    find -P "$1" -type l -print0
}

dc_os_backup_detect_usb() {
    local destination="${1:-}"
    local source
    local device
    local filesystem
    local mountpoint
    local free_bytes
    local ancestry
    local name
    local type
    local transport
    local removable
    local disk_count=0
    local disk_device=
    local disk_transport=
    local disk_removable=

    [[ -d "$destination" && -r "$destination" && -x "$destination" ]] || return 1
    source="$(findmnt -rn -o SOURCE --target "$destination" 2>/dev/null)" || return 1
    filesystem="$(findmnt -rn -o FSTYPE --target "$destination" 2>/dev/null)" || return 1
    mountpoint="$(findmnt -rn -o TARGET --target "$destination" 2>/dev/null)" || return 1
    [[ -n "$source" && -n "$filesystem" && -n "$mountpoint" ]] || return 1

    device="${source%%\[*}"
    [[ -b "$device" ]] || return 1
    ancestry="$(lsblk -s -nrpo NAME,TYPE,TRAN,RM -- "$device" 2>/dev/null)" || return 1
    while IFS=$' \t' read -r name type transport removable; do
        [[ "$type" == disk ]] || continue
        disk_count=$((disk_count + 1))
        disk_device="$name"
        disk_transport="$transport"
        disk_removable="$removable"
    done <<< "$ancestry"

    ((disk_count == 1)) || return 1
    [[ "$disk_transport" == usb || "$disk_removable" == 1 ]] || return 1
    free_bytes="$(df -B1 --output=avail -- "$destination" 2>/dev/null | tail -n 1 | tr -d '[:space:]')"
    [[ "$free_bytes" =~ ^[0-9]+$ ]] || return 1

    printf 'USB\t%s\t%s\t%s\t%s\n' "$device" "$disk_device" "$free_bytes" "$mountpoint"
}

dc_os_backup_publish_new_file() {
    local temporary="${1:-}"
    local destination="${2:-}"

    [[ -f "$temporary" && ! -e "$destination" && ! -L "$destination" ]] || return 1
    mv -nT -- "$temporary" "$destination" || return 1
    [[ ! -e "$temporary" && ! -L "$temporary" ]]
}

dc_os_backup_copy() {
    local source="${1:-}"
    local destination="${2:-}"
    local parent
    local basename
    local temporary

    [[ -f "$source" && ! -L "$source" && ! -e "$destination" && ! -L "$destination" ]] || return 1
    parent="${destination%/*}"
    basename="${destination##*/}"
    temporary="$(mktemp --tmpdir="$parent" ".${basename}.backup.XXXXXXXX")" || return 1
    if ! cp -- "$source" "$temporary"; then
        rm -f -- "$temporary"
        return 1
    fi
    if ! dc_os_backup_publish_new_file "$temporary" "$destination"; then
        rm -f -- "$temporary"
        return 1
    fi
}

dc_os_backup_publish_catalog() {
    dc_os_backup_publish_new_file "${1:-}" "${2:-}"
}
