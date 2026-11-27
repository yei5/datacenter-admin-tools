datacenter_dispatch() {
    local action="${1:-}"
    local function_name="dc_${action}_run"

    if ! declare -F "$function_name" >/dev/null; then
        dc_error "La funcionalidad seleccionada no está disponible."
        return 1
    fi

    "$function_name"
}

datacenter_show_menu() {
    local selection

    while true; do
        printf '\nAdministración de Data Center\n'
        printf '1. Consultar usuarios y último inicio de sesión\n'
        printf '2. Consultar almacenamiento\n'
        printf '3. Buscar los diez archivos más grandes\n'
        printf '4. Consultar memoria y swap\n'
        printf '5. Respaldar un directorio en USB\n'
        printf '6. Salir\n'
        printf 'Seleccione una opción: '

        if ! IFS= read -r selection; then
            printf '\nFin de la entrada. Cerrando la aplicación.\n'
            return 0
        fi

        if ! dc_validate_menu_selection "$selection"; then
            dc_error "Seleccione un número entre 1 y 6."
            continue
        fi

        if [[ "$selection" == 6 ]]; then
            printf 'Aplicación finalizada.\n'
            return 0
        fi

        case "$selection" in
            1) datacenter_dispatch users || true ;;
            2) datacenter_dispatch storage || true ;;
            3) datacenter_dispatch file_analyzer || true ;;
            4) datacenter_dispatch memory || true ;;
            5) datacenter_dispatch backup || true ;;
        esac
    done
}
