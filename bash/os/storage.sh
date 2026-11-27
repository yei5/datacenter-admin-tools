dc_os_storage_read() {
    local source
    local total
    local available
    local target
    local disk
    local device
    local mounted
    local size
    local df_output

    if ! command -v df >/dev/null 2>&1 || ! command -v lsblk >/dev/null 2>&1; then
        dc_error "Se requieren df y lsblk para consultar el almacenamiento."
        return 1
    fi

    if df_output="$(df -B1 --output=source,size,avail,target 2>/dev/null)"; then
        while read -r source total available target; do
            [[ "$total" =~ ^[0-9]+$ && "$available" =~ ^[0-9]+$ ]] || continue
            printf '%s (%s)\t%s\t%s\tcomplete\n' "$source" "$target" "$total" "$available"
        done <<< "$df_output"
    else
        dc_report_unavailable "No se pudieron consultar los filesystems montados."
    fi

    while IFS= read -r disk; do
        [[ -n "$disk" ]] || continue
        mounted=0
        while IFS= read -r device; do
            [[ -n "$device" ]] || continue
            if [[ -n "$(lsblk -dnro MOUNTPOINTS "$device" 2>/dev/null | sed '/^[[:space:]]*$/d' | head -n 1)" ]]; then
                mounted=1
                break
            fi
        done < <(lsblk -nro NAME "$disk" 2>/dev/null)

        if ((mounted == 0)); then
            size="$(lsblk -dnbo SIZE "$disk" 2>/dev/null)"
            if [[ "$size" =~ ^[0-9]+$ ]]; then
                printf '/dev/%s\t%s\t\tunavailable\n' "$disk" "$size"
            else
                printf '/dev/%s\t\t\tunavailable\n' "$disk"
            fi
        fi
    done < <(lsblk -dnro NAME,TYPE 2>/dev/null | awk '$2 == "disk" { print $1 }')
}
