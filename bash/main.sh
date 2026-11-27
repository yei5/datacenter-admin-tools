#!/usr/bin/env bash

set -o pipefail

BASH_APP_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

load_app_modules() {
    local file
    local files=(
        "$BASH_APP_ROOT/utils/validation.sh"
        "$BASH_APP_ROOT/utils/formatting.sh"
        "$BASH_APP_ROOT/utils/errors.sh"
        "$BASH_APP_ROOT/os/users.sh"
        "$BASH_APP_ROOT/os/storage.sh"
        "$BASH_APP_ROOT/os/file_analyzer.sh"
        "$BASH_APP_ROOT/os/memory.sh"
        "$BASH_APP_ROOT/os/backup.sh"
        "$BASH_APP_ROOT/modules/users.sh"
        "$BASH_APP_ROOT/modules/storage.sh"
        "$BASH_APP_ROOT/modules/file_analyzer.sh"
        "$BASH_APP_ROOT/modules/memory.sh"
        "$BASH_APP_ROOT/modules/backup.sh"
        "$BASH_APP_ROOT/menu/menu.sh"
    )

    for file in "${files[@]}"; do
        if [[ ! -r "$file" ]]; then
            printf 'Error: no se puede cargar el módulo requerido: %s\n' "$file" >&2
            return 1
        fi
        # shellcheck source=/dev/null
        source "$file" || return 1
    done
}

main() {
    load_app_modules || return 1
    datacenter_show_menu
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
