dc_error() {
    printf 'Error: %s\n' "${1:-Ocurrió un error no especificado.}" >&2
}

dc_report_unavailable() {
    printf 'No disponible: %s\n' "${1:-No se pudo obtener el dato.}"
}

dc_report_partial() {
    printf 'Resultado parcial: %s\n' "${1:-Algunos datos no pudieron obtenerse.}"
}
