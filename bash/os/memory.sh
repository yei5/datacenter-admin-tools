dc_os_memory_read() {
    local meminfo="${DC_MEMINFO_PATH:-/proc/meminfo}"

    if [[ ! -r "$meminfo" ]]; then
        printf '\t\t\tunavailable\n'
        return 0
    fi

    awk '
        $1 == "MemAvailable:" { physical = $2 * 1024; has_physical = 1 }
        $1 == "SwapTotal:" { total = $2 * 1024; has_total = 1 }
        $1 == "SwapFree:" { free = $2 * 1024; has_free = 1 }
        END {
            if (has_total && has_free && total >= free) {
                used = total - free
                has_used = 1
            }
            if (has_physical && has_used) status = "complete"
            else if (has_physical || has_used) status = "partial"
            else status = "unavailable"
            if (has_physical) printf "%.0f", physical
            else printf "-"
            printf "\t"
            if (has_total) printf "%.0f", total
            else printf "-"
            printf "\t"
            if (has_used) printf "%.0f", used
            else printf "-"
            printf "\t%s\n", status
        }
    ' "$meminfo"
}
