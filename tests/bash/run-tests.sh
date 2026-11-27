#!/usr/bin/env bash

set -o pipefail

TEST_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
failures=0
total=0

while IFS= read -r -d '' test_file; do
    total=$((total + 1))
    printf 'Ejecutando %s\n' "${test_file#"$TEST_ROOT"/}"
    if ! bash "$test_file"; then
        failures=$((failures + 1))
        printf 'FALLÓ: %s\n' "$test_file" >&2
    fi
done < <(find "$TEST_ROOT/unit" "$TEST_ROOT/integration" -type f -name 'test-*.sh' -print0 2>/dev/null | sort -z)

if ((total == 0)); then
    printf 'No se encontraron pruebas Bash.\n'
    exit 1
fi

printf 'Pruebas Bash ejecutadas: %d; fallos: %d\n' "$total" "$failures"
((failures == 0))
