dc_users_get() {
    local raw
    local username
    local state
    local value
    local formatted

    raw="$(dc_os_users_read)" || return 1
    while IFS=$'\t' read -r username state value; do
        [[ -n "$username" ]] || continue
        case "$state" in
            known)
                formatted="$(dc_format_utc_epoch "$value")" || {
                    dc_report_unavailable "No se pudo normalizar el último login de $username."
                    printf '%s\tunavailable\t\n' "$username"
                    continue
                }
                printf '%s\tknown\t%s\n' "$username" "$formatted"
                ;;
            never|unavailable)
                printf '%s\t%s\t\n' "$username" "$state"
                ;;
            *)
                dc_report_unavailable "Estado de login no reconocido para $username."
                printf '%s\tunavailable\t\n' "$username"
                ;;
        esac
    done <<< "$raw"
}

dc_users_run() {
    local rows
    local username
    local state
    local timestamp

    rows="$(dc_users_get)" || {
        dc_error "No se pudo consultar la lista de cuentas locales."
        return 1
    }

    if [[ -z "$rows" ]]; then
        dc_report_unavailable "No se encontraron cuentas locales."
        return 0
    fi

    printf 'Cuenta\tÚltimo inicio de sesión\n'
    while IFS=$'\t' read -r username state timestamp; do
        case "$state" in
            known) printf '%s\t%s\n' "$username" "$timestamp" ;;
            never) printf '%s\tNunca inició sesión\n' "$username" ;;
            *) printf '%s\tNo disponible\n' "$username" ;;
        esac
    done <<< "$rows"
}
