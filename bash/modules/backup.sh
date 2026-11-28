dc_backup_emit_result() {
    local status="$1"
    local copied="$2"
    local failed="$3"
    local omitted="$4"
    local catalog_created="$5"
    local error
    local file_result
    shift 5

    printf 'META\t%s\t%s\t%s\t%s\t%s\n' "$status" "$copied" "$failed" "$omitted" "$catalog_created"
    for error in "$@"; do
        error="${error//$'\t'/ }"
        error="${error//$'\r'/ }"
        error="${error//$'\n'/ }"
        printf 'ERROR\t%s\n' "$error"
    done
    for file_result in "${DC_BACKUP_FILE_RESULTS[@]}"; do
        printf '%s\n' "$file_result"
    done
}

dc_backup_add_file_result() {
    local state="$1"
    local size="$2"
    local path="$3"
    local message="$4"
    local encoded_path
    local encoded_message

    encoded_path="$(printf '%s' "$path" | base64 -w 0)" || return 1
    encoded_message="$(printf '%s' "$message" | base64 -w 0)" || return 1
    DC_BACKUP_FILE_RESULTS+=("FILE"$'\t'"$state"$'\t'"$size"$'\t'"$encoded_path"$'\t'"$encoded_message")
}

dc_backup_csv_field() {
    local value="${1-}"

    if [[ "$value" == *','* || "$value" == *'"'* || "$value" == *$'\r'* || "$value" == *$'\n'* ]]; then
        value="${value//\"/\"\"}"
        printf '"%s"' "$value"
    else
        printf '%s' "$value"
    fi
}

dc_backup_path_is_within() {
    local root="$1"
    local path="${2%/}"
    [[ "$root" == / ]] || root="${root%/}"
    if [[ "$root" == / ]]; then
        [[ "$path" == /* ]]
        return
    fi
    [[ "$path" == "$root" || "$path" == "$root/"* ]]
}

dc_backup_validate_destination_ancestors() {
    local destination_root="$1"
    local relative_path="$2"
    local target_path="$destination_root/$relative_path"
    local current_path="${target_path%/*}"

    while dc_backup_path_is_within "$destination_root" "$current_path"; do
        [[ ! -L "$current_path" ]] || return 1
        if [[ -e "$current_path" && ! -d "$current_path" ]]; then
            return 1
        fi
        [[ "$current_path" == "$destination_root" ]] && break
        current_path="${current_path%/*}"
    done
    return 0
}

dc_backup_write_catalog() {
    local destination="$1"
    local index

    printf 'relative_path,name,last_modified_utc\r\n' > "$destination" || return 1
    for index in "${!DC_BACKUP_COPIED_PATHS[@]}"; do
        dc_backup_csv_field "${DC_BACKUP_COPIED_PATHS[$index]}" >> "$destination" || return 1
        printf ',' >> "$destination" || return 1
        dc_backup_csv_field "${DC_BACKUP_COPIED_NAMES[$index]}" >> "$destination" || return 1
        printf ',%s\r\n' "${DC_BACKUP_COPIED_TIMES[$index]}" >> "$destination" || return 1
    done
}

dc_backup_execute() (
    local requested_source="${1:-}"
    local requested_destination="${2:-}"
    local source_root
    local destination_root
    local usb_output
    local usb_record
    local record_type
    local volume_device
    local disk_device
    local free_bytes
    local mountpoint
    local mountpoint_real
    local usb_rows=()
    local files=()
    local directories=()
    local links=()
    local relative_paths=()
    local file_names=()
    local file_sizes=()
    local file_times=()
    local file_paths=()
    local target_paths=()
    local -a DC_BACKUP_COPIED_PATHS=()
    local -a DC_BACKUP_COPIED_NAMES=()
    local -a DC_BACKUP_COPIED_TIMES=()
    local -a DC_BACKUP_FILE_RESULTS=()
    local errors=()
    local preflight_errors=()
    local required_bytes=0
    local copied_count=0
    local failed_count=0
    local omitted_count=0
    local catalog_created=0
    local status=failed
    local work_dir
    local source_path
    local relative_path
    local file_name
    local target_path
    local file_size
    local file_epoch
    local timestamp
    local hash_source
    local hash_target
    local file_error
    local catalog_path
    local catalog_temp
    local index
    local directory
    local source_real
    local destination_real
    local max_integer=9223372036854775807

    work_dir="$(mktemp -d)" || {
        errors=('No se pudo crear el espacio temporal de trabajo.')
        dc_backup_emit_result failed 0 1 0 0 "${errors[@]}"
        exit 0
    }
    trap 'rm -rf -- "$work_dir"' EXIT

    if ! dc_validate_directory "$requested_source"; then
        errors=('El directorio de origen no existe o no es accesible.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    if ! dc_validate_directory "$requested_destination"; then
        errors=('El destino no existe o no es un directorio accesible.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    if ! dc_validate_backup_paths "$requested_source" "$requested_destination" 2>"$work_dir/path-errors"; then
        errors=('El destino del respaldo no puede estar dentro del origen.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    source_real="$(dc_canonical_directory "$requested_source")" || {
        errors=('No se pudo resolver el directorio de origen.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    }
    destination_real="$(dc_canonical_directory "$requested_destination")" || {
        errors=('No se pudo resolver el directorio de destino.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    }

    if ! usb_output="$(dc_os_backup_detect_usb "$destination_real" 2>"$work_dir/usb-errors")"; then
        errors=('El destino no está en un volumen USB/extraíble verificable y montado.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    while IFS= read -r usb_record; do
        [[ -n "$usb_record" ]] && usb_rows+=("$usb_record")
    done <<< "$usb_output"
    if ((${#usb_rows[@]} != 1)); then
        errors=('La identidad USB/extraíble del destino es ambigua o no está disponible.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    IFS=$'\t' read -r record_type volume_device disk_device free_bytes mountpoint <<< "${usb_rows[0]}"
    if [[ "$record_type" != USB || -z "$volume_device" || -z "$disk_device" ||
          ! "$free_bytes" =~ ^[0-9]+$ || -z "$mountpoint" ]]; then
        errors=('Los metadatos de USB/volumen están incompletos o no son válidos.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    if ! dc_validate_directory "$mountpoint"; then
        errors=('El punto de montaje del volumen extraíble no está disponible.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi
    mountpoint_real="$(dc_canonical_directory "$mountpoint")" || {
        errors=('No se pudo resolver el punto de montaje del volumen extraíble.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    }
    if ! dc_backup_path_is_within "$mountpoint_real" "$destination_real"; then
        errors=('El destino no pertenece al volumen USB/extraíble identificado.')
        dc_backup_emit_result failed 0 0 0 0 "${errors[@]}"
        exit 0
    fi

    if ! dc_os_backup_find_files "$source_real" > "$work_dir/files" 2>"$work_dir/find-errors"; then
        failed_count=$((failed_count + 1))
        errors+=('Ocurrieron errores al recorrer los archivos del origen.')
    fi
    if ! dc_os_backup_find_directories "$source_real" > "$work_dir/directories" 2>>"$work_dir/find-errors"; then
        failed_count=$((failed_count + 1))
        errors+=('Ocurrieron errores al recorrer los directorios del origen.')
    fi
    if ! dc_os_backup_find_links "$source_real" > "$work_dir/links" 2>>"$work_dir/find-errors"; then
        failed_count=$((failed_count + 1))
        errors+=('No se pudo contar todos los enlaces omitidos.')
    fi
    while IFS= read -r -d '' source_path; do
        links+=("$source_path")
    done < "$work_dir/links"
    omitted_count=${#links[@]}
    LC_ALL=C sort -z "$work_dir/files" > "$work_dir/files-sorted" || {
        errors+=('No se pudo ordenar el inventario de archivos.')
        dc_backup_emit_result failed 0 "$failed_count" "$omitted_count" 0 "${errors[@]}"
        exit 0
    }
    LC_ALL=C sort -z "$work_dir/directories" > "$work_dir/directories-sorted" || {
        errors+=('No se pudo ordenar el inventario de directorios.')
        dc_backup_emit_result failed 0 "$failed_count" "$omitted_count" 0 "${errors[@]}"
        exit 0
    }
    while IFS= read -r -d '' directory; do
        directories+=("$directory")
    done < "$work_dir/directories-sorted"

    while IFS= read -r -d '' source_path; do
        if [[ ! -f "$source_path" || -L "$source_path" ]]; then
            failed_count=$((failed_count + 1))
            errors+=('Un archivo desapareció o dejó de ser accesible durante la validación.')
            continue
        fi
        if [[ "$source_real" == / ]]; then
            relative_path="${source_path#/}"
        else
            relative_path="${source_path#"$source_real"/}"
        fi
        file_name="${source_path##*/}"
        if [[ -z "$relative_path" || "$relative_path" == /* || "$relative_path" == .. || "$relative_path" == ../* ]]; then
            failed_count=$((failed_count + 1))
            preflight_errors+=('Se encontró una ruta relativa inválida en el origen.')
            continue
        fi
        if ! file_size="$(stat -c '%s' -- "$source_path" 2>/dev/null)" ||
           [[ ! "$file_size" =~ ^[0-9]+$ ]]; then
            failed_count=$((failed_count + 1))
            errors+=('No se pudo consultar el tamaño de un archivo del origen.')
            continue
        fi
        if ! file_epoch="$(stat -c '%Y' -- "$source_path" 2>/dev/null)" ||
           [[ ! "$file_epoch" =~ ^-?[0-9]+$ ]]; then
            failed_count=$((failed_count + 1))
            errors+=('No se pudo consultar la fecha de modificación de un archivo.')
            continue
        fi
        if ! timestamp="$(date -u -d "@$file_epoch" +'%Y-%m-%dT%H:%M:%SZ' 2>/dev/null)"; then
            failed_count=$((failed_count + 1))
            errors+=('No se pudo normalizar a UTC una fecha de modificación.')
            continue
        fi
        if ((file_size > max_integer - required_bytes)); then
            errors+=('El tamaño total del origen excede el rango seguro de bytes.')
            dc_backup_emit_result failed 0 "$failed_count" "$omitted_count" 0 "${errors[@]}"
            exit 0
        fi
        required_bytes=$((required_bytes + file_size))
        target_path="$destination_real/$relative_path"
        relative_paths+=("$relative_path")
        file_names+=("$file_name")
        file_sizes+=("$file_size")
        file_times+=("$timestamp")
        file_paths+=("$source_path")
        target_paths+=("$target_path")
    done < "$work_dir/files-sorted"

    catalog_path="$destination_real/catalog.csv"
    if [[ -e "$catalog_path" || -L "$catalog_path" ]]; then
        preflight_errors+=('El catálogo ya existe en el destino; no se inició la copia.')
    fi
    for index in "${!directories[@]}"; do
        directory="${directories[$index]}"
        if [[ "$source_real" == / ]]; then
            relative_path="${directory#/}"
        else
            relative_path="${directory#"$source_real"/}"
        fi
        target_path="$destination_real/$relative_path"
        if [[ -L "$target_path" || ( -e "$target_path" && ! -d "$target_path" ) ]] ||
           ! dc_backup_validate_destination_ancestors "$destination_real" "$relative_path"; then
            preflight_errors+=('Un directorio del destino entraría en conflicto con el respaldo.')
        fi
    done
    for index in "${!relative_paths[@]}"; do
        relative_path="${relative_paths[$index]}"
        target_path="${target_paths[$index]}"
        if [[ "$relative_path" == catalog.csv || -e "$target_path" || -L "$target_path" ]] ||
           ! dc_backup_validate_destination_ancestors "$destination_real" "$relative_path"; then
            preflight_errors+=('Un archivo existente o una ruta insegura entraría en conflicto con el respaldo.')
        fi
    done
    if ((${#preflight_errors[@]} > 0)); then
        failed_count=$((failed_count + 1))
        errors+=("${preflight_errors[@]}")
        dc_backup_emit_result failed 0 "$failed_count" "$omitted_count" 0 "${errors[@]}"
        exit 0
    fi
    if ((required_bytes > free_bytes)); then
        errors+=('El volumen extraíble no tiene espacio libre suficiente para el respaldo.')
        dc_backup_emit_result failed 0 "$failed_count" "$omitted_count" 0 "${errors[@]}"
        exit 0
    fi

    for directory in "${directories[@]}"; do
        if [[ "$source_real" == / ]]; then
            relative_path="${directory#/}"
        else
            relative_path="${directory#"$source_real"/}"
        fi
        if [[ -L "$destination_real/$relative_path" ]] ||
           ! dc_backup_validate_destination_ancestors "$destination_real" "$relative_path" ||
           ! mkdir -p -- "$destination_real/$relative_path"; then
            failed_count=$((failed_count + 1))
            errors+=('No se pudo crear una carpeta del respaldo.')
        fi
    done
    for index in "${!relative_paths[@]}"; do
        source_path="${file_paths[$index]}"
        target_path="${target_paths[$index]}"
        file_error=
        if ! dc_backup_validate_destination_ancestors "$destination_real" "${relative_paths[$index]}" ||
           [[ -e "$target_path" || -L "$target_path" ]] ||
           ! mkdir -p -- "${target_path%/*}" ||
           ! dc_os_backup_copy "$source_path" "$target_path"; then
            failed_count=$((failed_count + 1))
            file_error='No se pudo crear el destino sin sobrescribir datos existentes.'
            errors+=('No se pudo copiar un archivo al destino.')
            dc_backup_add_file_result failed "${file_sizes[$index]}" "${relative_paths[$index]}" "$file_error"
            continue
        fi
        if ! hash_source="$(sha256sum -- "$source_path" 2>/dev/null)" ||
           ! hash_target="$(sha256sum -- "$target_path" 2>/dev/null)"; then
            failed_count=$((failed_count + 1))
            file_error='No se pudo verificar la integridad del archivo.'
            errors+=('No se pudo verificar la integridad de un archivo copiado.')
            dc_backup_add_file_result failed "${file_sizes[$index]}" "${relative_paths[$index]}" "$file_error"
            continue
        fi
        hash_source="${hash_source%% *}"
        hash_target="${hash_target%% *}"
        if [[ "$hash_source" != "$hash_target" ]]; then
            failed_count=$((failed_count + 1))
            file_error='El contenido copiado no coincide con el origen.'
            errors+=('La verificación de integridad no coincide con el origen.')
            dc_backup_add_file_result failed "${file_sizes[$index]}" "${relative_paths[$index]}" "$file_error"
            continue
        fi
        DC_BACKUP_COPIED_PATHS+=("${relative_paths[$index]}")
        DC_BACKUP_COPIED_NAMES+=("${file_names[$index]}")
        DC_BACKUP_COPIED_TIMES+=("${file_times[$index]}")
        dc_backup_add_file_result copied "${file_sizes[$index]}" "${relative_paths[$index]}" ''
    done
    copied_count=${#DC_BACKUP_COPIED_PATHS[@]}

    catalog_temp="$(mktemp --tmpdir="$destination_real" '.catalog.csv.XXXXXXXX' 2>/dev/null)" || catalog_temp=
    if [[ -z "$catalog_temp" ]]; then
        failed_count=$((failed_count + 1))
        errors+=('No se pudo crear el archivo temporal del catálogo.')
    else
        if ! dc_backup_write_catalog "$catalog_temp" ||
           ! dc_os_backup_publish_catalog "$catalog_temp" "$catalog_path"; then
            rm -f -- "$catalog_temp"
            failed_count=$((failed_count + 1))
            errors+=('No se pudo publicar el catálogo CSV.')
        else
            catalog_created=1
        fi
    fi

    status=complete
    if ((failed_count > 0 || omitted_count > 0)); then
        status=partial
        if ((copied_count == 0 && failed_count > 0)); then
            status=failed
        fi
    fi
    dc_backup_emit_result "$status" "$copied_count" "$failed_count" "$omitted_count" "$catalog_created" "${errors[@]}"
)

dc_backup_run() {
    local source
    local destination
    local result
    local line
    local record
    local status
    local copied
    local failed
    local omitted
    local catalog_created
    local encoded_message
    local file_path
    local file_size

    read -r -p "Ingrese el directorio de origen: " source || {
        dc_error "No se recibió un directorio de origen."
        return 1
    }
    read -r -p "Ingrese el directorio de destino en la memoria USB: " destination || {
        dc_error "No se recibió un directorio de destino."
        return 1
    }
    result="$(dc_backup_execute "$source" "$destination")" || {
        dc_error "No se pudo ejecutar el respaldo."
        return 1
    }
    while IFS=$'\t' read -r record status copied failed omitted catalog_created; do
        case "$record" in
            META)
                printf 'Estado del respaldo: %s\n' "$status"
                printf 'Archivos copiados: %s\n' "$copied"
                printf 'Archivos fallidos: %s\n' "$failed"
                printf 'Enlaces omitidos: %s\n' "$omitted"
                if [[ "$catalog_created" == 1 ]]; then
                    printf 'Catálogo: %s/catalog.csv\n' "$destination"
                fi
                ;;
            ERROR)
                dc_error "$status"
                ;;
            FILE)
                file_path="$(printf '%s' "$failed" | base64 --decode 2>/dev/null)"
                file_size="$copied"
                encoded_message="$omitted"
                if [[ "$status" == copied ]]; then
                    printf 'Archivo copiado: %q (%s bytes)\n' "$file_path" "$file_size"
                else
                    encoded_message="$(printf '%s' "$encoded_message" | base64 --decode 2>/dev/null)"
                    dc_error "No se pudo respaldar $(printf '%q' "$file_path"): $encoded_message"
                fi
                ;;
        esac
    done <<< "$result"
}
