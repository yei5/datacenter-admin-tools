dc_os_users_read() {
    local username
    local password
    local uid
    local rest
    local output
    local latest
    local last_login
    local epoch
    local state

    [[ -r /etc/passwd ]] || {
        dc_error "No se puede leer el inventario local de cuentas."
        return 1
    }

    while IFS=: read -r username password uid rest; do
        [[ -n "$username" ]] || continue
        state=unavailable
        last_login=

        if command -v lastlog >/dev/null 2>&1; then
            if output="$(LC_ALL=C lastlog --user "$username" 2>/dev/null)"; then
                latest="$(printf '%s\n' "$output" | tail -n 1)"
                if [[ "$latest" == *"**Never logged in**"* ]]; then
                    state=never
                else
                    last_login="$(printf '%s\n' "$latest" | sed -nE 's/^.*((Mon|Tue|Wed|Thu|Fri|Sat|Sun)[[:space:]]+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[[:space:]]+[0-9]{1,2}[[:space:]]+[0-9:]{8}([[:space:]]+[+-][0-9]{4})?[[:space:]]+[0-9]{4}).*$/\1/p')"
                    if [[ -n "$last_login" ]] && epoch="$(date -d "$last_login" +%s 2>/dev/null)"; then
                        state=known
                    else
                        last_login=
                    fi
                fi
            fi
        fi

        if [[ "$state" == known ]]; then
            printf '%s\tknown\t%s\n' "$username" "$epoch"
        else
            printf '%s\t%s\t\n' "$username" "$state"
        fi
    done < /etc/passwd
}
