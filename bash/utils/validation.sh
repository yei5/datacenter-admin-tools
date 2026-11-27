dc_validate_menu_selection() {
    [[ "${1:-}" =~ ^[1-6]$ ]]
}

dc_validate_directory() {
    local path="${1:-}"
    [[ -n "$path" && -d "$path" && -r "$path" && -x "$path" ]]
}

dc_canonical_directory() {
    local path="${1:-}"
    (CDPATH= cd -- "$path" 2>/dev/null && pwd -P)
}

dc_validate_backup_paths() {
    local source_path="${1:-}"
    local destination_path="${2:-}"
    local source_real
    local destination_real

    dc_validate_directory "$source_path" || {
        dc_error "El directorio de origen no existe o no es accesible."
        return 1
    }
    dc_validate_directory "$destination_path" || {
        dc_error "El destino no existe o no es un directorio accesible."
        return 1
    }

    source_real="$(dc_canonical_directory "$source_path")" || return 1
    destination_real="$(dc_canonical_directory "$destination_path")" || return 1
    source_real="${source_real%/}"
    destination_real="${destination_real%/}"

    if [[ "$destination_real" == "$source_real" || "$destination_real" == "$source_real/"* ]]; then
        dc_error "El destino del respaldo no puede estar dentro del origen."
        return 1
    fi

    return 0
}
