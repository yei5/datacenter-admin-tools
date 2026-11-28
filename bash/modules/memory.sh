dc_memory_get() {
    local raw
    local physical
    local total
    local used
    local status
    local percent=na

    raw="$(dc_os_memory_read)" || return 1
    IFS=$'\t' read -r physical total used status <<< "$raw"

    if [[ ! "$physical" =~ ^[0-9]+$ ]]; then
        physical=
        [[ "$status" == complete ]] && status=partial
    fi
    if [[ ! "$total" =~ ^[0-9]+$ ]]; then
        total=
        used=
        [[ "$status" == complete ]] && status=partial
    elif [[ ! "$used" =~ ^[0-9]+$ ]]; then
        used=
        [[ "$status" == complete ]] && status=partial
    elif ((used > total)); then
        used=
        status=partial
    elif ((total > 0)); then
        percent="$(LC_ALL=C awk -v used="$used" -v total="$total" 'BEGIN { printf "%.2f", used * 100 / total }')"
    elif ((used != 0)); then
        total=
        used=
        status=partial
    fi

    printf 'META\t%s\t%s\t%s\t%s\t%s\n' "$status" "${physical:--}" "${total:--}" "${used:--}" "$percent"
}

dc_memory_run() {
    local result
    local record
    local status
    local physical
    local total
    local used
    local percent
    local physical_text="No disponible"
    local used_text="No disponible"
    local percent_text="No aplicable"

    result="$(dc_memory_get)" || {
        dc_error "No se pudo consultar la memoria."
        return 1
    }
    IFS=$'\t' read -r record status physical total used percent <<< "$result"
    [[ "$physical" == - ]] && physical=
    [[ "$total" == - ]] && total=
    [[ "$used" == - ]] && used=
    [[ -n "$physical" ]] && physical_text="$(dc_format_bytes "$physical")"
    [[ -n "$used" ]] && used_text="$(dc_format_bytes "$used")"
    [[ "$percent" != na && -n "$percent" ]] && percent_text="$(dc_format_percent "$percent")"

    printf 'Memoria física disponible (bytes): %s\n' "$physical_text"
    if [[ "$total" == 0 ]]; then
        printf 'Swap: No disponible\nPorcentaje de uso: No aplicable\n'
    else
        printf 'Swap utilizado (bytes): %s\nPorcentaje de uso: %s%%\n' "$used_text" "$percent_text"
    fi
    [[ "$status" == complete ]] || dc_report_partial "Algunos datos de memoria o swap no estuvieron disponibles."
}
