#!/usr/bin/env bash

set -o pipefail

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/main.sh"

MENU_INPUTS=(invalid 1 1 6)
MENU_INPUT_INDEX=0
USER_ACTION_COUNT=0

read() {
    local variable
    local argument
    for argument in "$@"; do
        variable="$argument"
    done
    if ((MENU_INPUT_INDEX >= ${#MENU_INPUTS[@]})); then
        return 1
    fi
    printf -v "$variable" '%s' "${MENU_INPUTS[$MENU_INPUT_INDEX]}"
    MENU_INPUT_INDEX=$((MENU_INPUT_INDEX + 1))
    return 0
}

source() {
    if [[ "${1:-}" == */modules/users.sh ]]; then
        return 0
    fi
    builtin source "$@"
}

dc_users_run() {
    USER_ACTION_COUNT=$((USER_ACTION_COUNT + 1))
    if ((USER_ACTION_COUNT == 1)); then
        dc_error 'Fallo simulado de la operación.'
        return 1
    fi
    printf 'Operación de prueba completada.\n'
}

fixture="$(mktemp -d)"
test_pid="$BASHPID"
trap 'if [[ "$BASHPID" == "$test_pid" ]]; then rm -rf -- "$fixture"; fi' EXIT
main > "$fixture/stdout" 2> "$fixture/stderr"
unset -f source

for option in \
    'Consultar usuarios y último inicio de sesión' \
    'Consultar almacenamiento' \
    'Buscar los diez archivos más grandes' \
    'Consultar memoria y swap' \
    'Respaldar un directorio en USB'; do
    grep -Fq -- "$option" "$fixture/stdout" || {
        printf 'Menu omitted a required option: %s\n' "$option" >&2
        exit 1
    }
done
grep -Fq 'Seleccione un número entre 1 y 6' "$fixture/stderr" || {
    printf 'Invalid menu selection was not reported.\n' >&2
    exit 1
}
grep -Fq 'Fallo simulado de la operación.' "$fixture/stderr" || {
    printf 'Operation error was not reported. stderr=%s stdout=%s\n' \
        "$(cat "$fixture/stderr")" "$(cat "$fixture/stdout")" >&2
    exit 1
}
grep -Fq 'Operación de prueba completada.' "$fixture/stdout" || {
    printf 'Menu did not continue after an operation error.\n' >&2
    exit 1
}
grep -Fq 'Aplicación finalizada.' "$fixture/stdout" || {
    printf 'Menu did not exit explicitly.\n' >&2
    exit 1
}
[[ "$USER_ACTION_COUNT" == 2 ]] || {
    printf 'Menu did not return after success and failure.\n' >&2
    exit 1
}

printf 'Bash menu integration fixtures passed.\n'
