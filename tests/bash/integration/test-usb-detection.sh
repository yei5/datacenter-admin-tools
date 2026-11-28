#!/usr/bin/env bash

set -o pipefail

if ! command -v lsblk >/dev/null 2>&1; then
    printf 'USB gate=BLOCKED; lsblk is unavailable\n'
    exit 0
fi

confirmed=0
mounted=0
while IFS= read -r disk; do
    [[ -n "$disk" ]] || continue
    disk_path="/dev/$disk"
    disk_type="$(lsblk -dnro TYPE "$disk_path" 2>/dev/null)"
    transport="$(lsblk -dnro TRAN "$disk_path" 2>/dev/null)"
    removable="$(lsblk -dnro RM "$disk_path" 2>/dev/null)"
    [[ "$disk_type" == disk && ( "$transport" == usb || "$removable" == 1 ) ]] || continue

    while IFS= read -r related_device; do
        [[ -n "$related_device" ]] || continue
        [[ "$related_device" != "$disk" ]] || continue
        related_path="/dev/$related_device"
        filesystem="$(lsblk -dnro FSTYPE "$related_path" 2>/dev/null)"
        mountpoint="$(lsblk -dnro MOUNTPOINTS "$related_path" 2>/dev/null)"
        if [[ -n "$filesystem" ]]; then
            confirmed=1
            [[ -n "$mountpoint" ]] && mounted=1
            break
        fi
    done < <(lsblk -nro NAME "$disk_path" 2>/dev/null)
done < <(lsblk -dnro NAME,TYPE 2>/dev/null | awk '$2 == "disk" { print $1 }')

if ((confirmed)); then
    printf 'USB gate=POSITIVE; verified removable device-volume relationship; mounted_volume=%s\n' "$mounted"
else
    printf 'USB gate=BLOCKED; no dedicated USB with verifiable device-volume relation is available\n'
fi
