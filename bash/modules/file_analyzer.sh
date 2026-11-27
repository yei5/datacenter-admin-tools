dc_file_analyzer_get() {
    local requested_root="${1:-}"
    local root
    local raw
    local line
    local record
    local value
    local encoded
    local status=failed
    local omitted_count=0
    local error_count=0
    local file_path
    local name
    local relative_path
    local decoded

    dc_validate_directory "$requested_root" || {
        dc_error "La ubicación no existe o no es accesible."
        printf 'META\tfailed\t0\t1\n'
        return 0
    }
    root="$(dc_canonical_directory "$requested_root")" || return 1
    raw="$(dc_os_file_analyzer_read "$root")" || return 1

    while IFS= read -r line; do
        IFS=$'\t' read -r record value encoded _ <<< "$line"
        case "$record" in
            META)
                status="$value"
                IFS=$'\t' read -r _ _ omitted_count error_count <<< "$line"
                ;;
            FILE)
                local size="$value"
                decoded="$(printf '%s' "$encoded" | base64 --decode 2>/dev/null)" || {
                    error_count=$((error_count + 1))
                    status=partial
                    continue
                }
                file_path="$decoded"
                name="${file_path##*/}"
                if [[ "$root" == / ]]; then
                    relative_path="${file_path#/}"
                else
                    relative_path="${file_path#"$root"/}"
                fi
                printf 'FILE\t%s\t%s\t%s\t%s\n' "$size" "$name" "$file_path" "$relative_path"
                ;;
        esac
    done <<< "$raw"

    printf 'META\t%s\t%s\t%s\n' "$status" "$omitted_count" "$error_count"
}

dc_file_analyzer_run() {
    local root
    local results
    local line
    local record
    local size
    local name
    local full_path
    local relative_path
    local status
    local omitted_count
    local error_count
    local file_count=0

    read -r -p "Ingrese la ubicación que desea analizar: " root || {
        dc_error "No se recibió una ubicación."
        return 1
    }
    results="$(dc_file_analyzer_get "$root")" || return 1

    while IFS= read -r line; do
        IFS=$'\t' read -r record size name full_path relative_path status omitted_count error_count <<< "$line"
        if [[ "$record" == FILE ]]; then
            if ((file_count == 0)); then
                printf 'Tamaño (bytes)\tNombre\tTrayectoria completa\n'
            fi
            printf '%s\t%s\t%s\n' "$size" "$name" "$full_path"
            file_count=$((file_count + 1))
        elif [[ "$record" == META ]]; then
            case "$size" in
                empty) dc_print_status empty "No hay archivos para mostrar." ;;
                partial) dc_report_partial "Se encontraron $omitted_count enlaces omitidos y $error_count errores de recorrido." ;;
                failed) dc_error "No se pudo analizar la ubicación." ;;
            esac
        fi
    done <<< "$results"
}
