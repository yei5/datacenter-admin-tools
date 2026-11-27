dc_storage_get() {
    local raw
    local identifier
    local total
    local free
    local status

    raw="$(dc_os_storage_read)" || return 1
    while IFS=$'\t' read -r identifier total free status; do
        [[ -n "$identifier" ]] || continue
        if [[ ! "$total" =~ ^[0-9]+$ ]]; then
            total=
            free=
            status=unavailable
        elif [[ "$status" == complete ]]; then
            if [[ ! "$free" =~ ^[0-9]+$ ]] || ((free > total)); then
                free=
                status=unavailable
            fi
        else
            free=
            status=unavailable
        fi
        printf '%s\t%s\t%s\t%s\n' "$identifier" "$total" "$free" "$status"
    done <<< "$raw"
}

dc_storage_run() {
    local rows
    local identifier
    local total
    local free
    local status
    local total_text
    local free_text

    rows="$(dc_storage_get)" || {
        dc_error "No se pudo consultar el almacenamiento."
        return 1
    }

    if [[ -z "$rows" ]]; then
        dc_report_unavailable "No se encontraron filesystems ni dispositivos."
        return 0
    fi

    printf 'Dispositivo\tTamaño total (bytes)\tEspacio libre (bytes)\tEstado\n'
    while IFS=$'\t' read -r identifier total free status; do
        total_text="No disponible"
        free_text="No disponible"
        [[ -n "$total" ]] && total_text="$(dc_format_bytes "$total")"
        [[ -n "$free" ]] && free_text="$(dc_format_bytes "$free")"
        printf '%s\t%s\t%s\t%s\n' "$identifier" "$total_text" "$free_text" "$status"
    done <<< "$rows"
}
