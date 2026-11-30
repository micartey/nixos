#!/usr/bin/env bash
set -euo pipefail

route=$(ip -o route get 1.1.1.1) || {
    printf 'Could not determine the active IPv4 route.\n' >&2
    exit 1
}

if [[ "$route" =~ [[:space:]]dev[[:space:]]([^[:space:]]+) ]]; then
    interface=${BASH_REMATCH[1]}
else
    printf 'No network interface found on the active IPv4 route.\n' >&2
    exit 1
fi

net_device="/sys/class/net/$interface/device"
if [[ ! -e "$net_device" ]]; then
    printf 'Default-route interface %s is not backed by a PCI device.\n' "$interface" >&2
    exit 1
fi

pci_device=$(readlink -f -- "$net_device")
pci_address=${pci_device##*/}
if [[ ! "$pci_address" =~ ^[[:xdigit:]]{4}:[[:xdigit:]]{2}:[[:xdigit:]]{2}\.[[:xdigit:]]$ ]]; then
    printf 'Could not determine a PCI address for interface %s.\n' "$interface" >&2
    exit 1
fi

device_class=$(<"$pci_device/class")
if [[ "$device_class" != 0x02* ]]; then
    printf 'PCI device %s for interface %s is not a network controller.\n' "$pci_address" "$interface" >&2
    exit 1
fi

driver_link="$pci_device/driver"
if [[ ! -L "$driver_link" ]]; then
    printf 'No driver is bound to network controller %s.\n' "$pci_address" >&2
    exit 1
fi

driver=$(basename -- "$(readlink -f -- "$driver_link")")
driver_directory="/sys/bus/pci/drivers/$driver"
if [[ ! -e "$driver_directory/unbind" || ! -e "$driver_directory/bind" ]]; then
    printf 'Driver %s does not support PCI unbind/bind for %s.\n' "$driver" "$pci_address" >&2
    exit 1
fi

printf 'Resetting network controller for %s (PCI %s, driver %s).\n' "$interface" "$pci_address" "$driver"
printf 'Network traffic will be interrupted briefly.\n'

device_unbound=0
restore_controller() {
    if (( device_unbound )); then
        printf '%s\n' "$pci_address" > "$driver_directory/bind" || true
    fi
}
trap restore_controller EXIT

printf '%s\n' "$pci_address" > "$driver_directory/unbind"
device_unbound=1
sleep 2
printf '%s\n' "$pci_address" > "$driver_directory/bind"
device_unbound=0
trap - EXIT

printf 'Network controller rebound; NetworkManager should reconnect automatically.\n'
