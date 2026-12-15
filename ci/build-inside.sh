#!/usr/bin/env bash
# Bouwt de ISO. Draait als root in een Arch Linux-container (zie bouw.sh, bouw.ps1 en de GitHub-workflow).
#   build-inside.sh <bronmap> <uitvoermap>
set -euo pipefail
SRC=$(realpath "$1"); mkdir -p "$2"; OUT=$(realpath "$2"); W=/var/tmp/novaos-bouw
[[ -e /.dockerenv || -e /run/.containerenv || ${NOVA_HOST:-} == 1 ]] || {
    echo "Dit script past pacman aan en hoort in een container. Gebruik bouw.sh of bouw.ps1."; exit 1; }
[[ -e $W ]] && { echo "$W bestaat al; verwijder die map eerst."; exit 1; }
step() { printf '\n\033[1;31m==>\033[0;1m %s\033[0m\n' "$*"; }

step "Pakketbronnen instellen"
pacman-key --init
pacman-key --populate archlinux
if ! grep -q '^\[cachyos\]' /etc/pacman.conf; then
    for ks in keyserver.ubuntu.com keys.openpgp.org; do
        pacman-key --recv-keys F3B607488DB35A47 --keyserver "$ks" && break
    done
    pacman-key --lsign-key F3B607488DB35A47
    sed -i '/^\[core\]$/i[cachyos]\nServer = https://mirror.cachyos.org/repo/$arch/$repo\n' /etc/pacman.conf
fi
pacman -Syu --noconfirm --needed archiso cachyos-keyring mkinitcpio-archiso squashfs-tools grub git base-devel python sudo curl
id builder &>/dev/null || useradd -m builder
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/novaos-builder

step "NovaOS-bureaubladpakket maken"
mkdir -p "$W/repo"
cp -r "$SRC/packages/nova-desktop" "$W/pkg"
cp -r "$SRC/iso" "$W/iso"
chown -R builder "$W"
(cd "$W/pkg" && sudo -u builder env PKGEXT=.pkg.tar.zst PKGDEST="$W/repo" makepkg -d --noconfirm)
(cd "$W/repo" && repo-add -q nova.db.tar.gz nova-desktop-*.pkg.tar.zst && cp nova-desktop-*.pkg.tar.zst nova-desktop.pkg.tar.zst)

step "CachyOS-profiel ophalen en omzetten"
COMMIT=${NOVA_UPSTREAM:-$(cat "$SRC/iso/UPSTREAM_COMMIT")}
git clone -q https://github.com/CachyOS/CachyOS-Live-ISO.git "$W/profiel"
git -C "$W/profiel" checkout -q "$COMMIT"
python3 "$W/iso/apply.py" "$W/profiel" "$W/repo"

step "Pakketnamen controleren"
# CachyOS en Arch wijzigen doorlopend. Een verdwenen bijzaak mag de bouw niet breken, een kernonderdeel wel.
L="$W/profiel/archiso/packages_desktop.x86_64"; DB="$W/db"; mkdir -p "$DB"
P=(pacman --config "$W/profiel/archiso/pacman.conf" --dbpath "$DB" --noconfirm)
"${P[@]}" -Sy >/dev/null
known() { "${P[@]}" -Spdd "$1" &>/dev/null; }
while read -r n; do
    known "$n" && continue
    case $n in
        base|linux-cachyos|linux-cachyos-lts|linux-firmware|mkinitcpio*|nova-desktop|cachyos-calamares|plasma-*|networkmanager|grub|syslinux|sudo|arch-install-scripts|kdialog)
            echo "FOUT: onmisbaar pakket '$n' bestaat niet meer. Probeer: NOVA_UPSTREAM=master"; exit 1 ;;
    esac
    echo "Let op: pakket '$n' bestaat niet meer en is overgeslagen."
    grep -vxF -- "$n" "$L" > "$L.nieuw" && mv "$L.nieuw" "$L"
done < <(cat "$L")
for n in $(sed -n 's/^    - //p' "$W/profiel/archiso/airootfs/usr/share/novaos-installer/netinstall-nova.yaml"); do
    known "$n" || echo "Let op: '$n' uit de installatiekeuzes bestaat niet (meer) en wordt bij installatie overgeslagen."
done

step "ISO bouwen (duurt 20 tot 60 minuten)"
chown -R builder "$W/profiel"
(cd "$W/profiel" && sudo -H -E -u builder ./buildiso.sh -p desktop) || true    # het script geeft zelf geen betrouwbare foutcode
iso=$(find "$W/profiel/out" -name 'novaos-*.iso' -size +500M | head -1)
[[ -n $iso ]] || { echo "FOUT: er is geen ISO gemaakt. Zie de meldingen hierboven."; exit 1; }
name="NovaOS-$(date +%Y.%m.%d)-x86_64.iso"
mv "$iso" "$OUT/$name"
(cd "$OUT" && sha256sum "$name" > "$name.sha256")
step "Klaar: $name ($(du -h "$OUT/$name" | cut -f1))"
