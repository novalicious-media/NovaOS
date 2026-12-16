#!/usr/bin/env bash
# boot-test.sh <iso> <uefi|bios> <uitvoermap>: start de ISO in QEMU en maakt elke 30 seconden een schermafdruk.
# Slaagt als het NovaOS-bureaublad (veel rood en zwart) in beeld komt.
set -euo pipefail
iso=$1 fw=$2 out=$3; mkdir -p "$out"; sock=$(mktemp -u); ok=0
qemu-img create -q -f qcow2 "$out/schijf.qcow2" 60G
args=(-m 6G -smp 4 -cdrom "$iso" -boot d -vga virtio -display none -monitor "unix:$sock,server,nowait" -nic user -device qemu-xhci -device usb-tablet -drive "file=$out/schijf.qcow2,if=virtio,format=qcow2")
if [[ -r /dev/kvm && -w /dev/kvm ]]; then args+=(-enable-kvm -cpu host); fi
if [[ $fw == uefi ]]; then
    for code in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd ""; do [[ -e $code ]] && break; done
    [[ -n $code ]] || { echo "UEFI-firmware (pakket ovmf) ontbreekt."; exit 1; }
    cp "${code/CODE/VARS}" "$out/vars.fd"
    args+=(-drive "if=pflash,format=raw,readonly=on,file=$code" -drive "if=pflash,format=raw,file=$out/vars.fd")
fi
qemu-system-x86_64 "${args[@]}" & vm=$!
trap 'kill $vm 2>/dev/null || true' EXIT
hmp() { python3 - "$sock" "$1" <<'P'
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(.3); s.recv(65536)
s.sendall((sys.argv[2] + "\n").encode()); time.sleep(1.5)
P
}
for i in $(seq 1 16); do
    sleep 30
    kill -0 "$vm" || { echo "De virtuele pc is gestopt."; exit 1; }
    hmp "screendump $PWD/$out/scherm.ppm"
    convert "$out/scherm.ppm" "$(printf '%s/%02d.png' "$out" "$i")"
    # de rode linten van de achtergrond: rood duidelijk sterker dan groen, in het kwart rechtsonder
    read -r r g < <(convert "$out/scherm.ppm" -gravity SouthEast -crop 40%x40%+0+0 +repage -resize '1x1!' -format '%[fx:round(255*r)] %[fx:round(255*g)]\n' info:)
    echo "$((i*30)) s: rood=$r groen=$g"
    if (( r > 70 && r > 3*g )); then ok=$((ok+1)); (( ok >= 3 )) && break; fi
done
if (( ok >= 1 )); then      # 'NovaOS installeren' is de standaardknop: Enter opent het installatieprogramma
    hmp "sendkey ret"
    for i in 30 60 90 120 150; do
        sleep 30; hmp "screendump $PWD/$out/scherm.ppm"
        convert "$out/scherm.ppm" "$(printf '%s/installer-%03d.png' "$out" "$i")"
    done
fi
if (( ok >= 1 )); then      # door de schermen van het installatieprogramma bladeren (Alt+N = volgende)
    for i in 1 2 3 4 5; do
        hmp "sendkey alt-n"; sleep 6; hmp "screendump $PWD/$out/scherm.ppm"; convert "$out/scherm.ppm" "$out/stap-$i.png"
    done
fi
if (( ok >= 1 )) && [[ ${LOGBOEK:-} == 1 ]]; then      # logboek en versies in beeld, handig als het installatieprogramma niet opent
    n=0
    hmp "sendkey ret"; sleep 2; hmp "sendkey ctrl-alt-t"; sleep 12
    while IFS= read -r regel; do
        n=$((n+1)); python3 ci/typ.py "$sock" "clear; $regel\n"; sleep "${WACHT:-12}"
        hmp "screendump $PWD/$out/scherm.ppm"; convert "$out/scherm.ppm" "$out/logboek-$n.png"
    done <<'L'
tail -n 30 ~/cachy-install.log | cut -c1-150
pacman -Q plasma-desktop cachyos-calamares python; ls -d /usr/share/plasma/plasmoids/*kicker*; find /usr/share/icons/breeze-dark -name 'view-app-grid*'; ls /usr/lib/qt6/plugins/plasma/applets | grep -i kicker; which dbus-launch pkexec
sudo nova-patch-installer; echo rc=$?; ls /usr/share/calamares/branding /etc/calamares /etc/calamares/modules | head -40
pkexec-wrapper calamares -D6 2>&1 | cut -c1-150 | tail -n 25
L
fi
rm -f "$out/scherm.ppm" "$out/vars.fd" "$out/schijf.qcow2"
(( ok >= 1 )) && echo "Geslaagd: het bureaublad staat in beeld." || { echo "Het bureaublad is niet herkend; bekijk de schermafdrukken."; exit 1; }
