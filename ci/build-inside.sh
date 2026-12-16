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

step "Installatieprogramma op samenhang controleren"
# Arch vernieuwt kpmcore soms eerder dan CachyOS het installatieprogramma herbouwt. Dan start het niet.
# In dat geval nemen we de nieuwste kpmcore uit het Arch-archief die er nog wel bij past.
C="$W/controle"; mkdir -p "$C"
pacman -Swdd --noconfirm --cachedir "$C" cachyos-calamares kpmcore >/dev/null
so() { local d; d=$(mktemp -d); bsdtar -xf "$1" -C "$d" usr; grep -rahoE 'libkpmcore\.so\.[0-9]+' "$d/usr" | sort | uniq -c | sort -rn | awk 'NR==1{print $2}'; }
cala=$(ls "$C"/cachyos-calamares-[0-9]*.zst); kpm=$(ls "$C"/kpmcore-[0-9]*.zst)
nodig=$(so "$cala"); heeft=$(so "$kpm"); echo "Nodig: $nodig, aanwezig: $heeft"
if [[ $nodig != "$heeft" ]]; then
    A=https://archive.archlinux.org/packages/k/kpmcore; kpm=
    # eerst precies de versie waarmee het installatieprogramma is gebouwd, daarna andere stabiele versies
    gebouwd=$(bsdtar -xOf "$cala" .BUILDINFO | sed -n 's/^installed = \(kpmcore-[0-9].*\)$/\1/p' | head -1); echo "Gebouwd met: ${gebouwd:-onbekend}"
    lijst=$(curl -fsSL "$A/" | grep -oE 'href="kpmcore-[0-9][^"]*x86_64\.pkg\.tar\.zst"' | grep -vE '\.[789][0-9]-[0-9]' | cut -d'"' -f2 | sort -rV | head -12)
    for f in ${gebouwd:+$gebouwd.pkg.tar.zst} $lijst; do
        curl -fsSL "$A/$f" -o "$C/oud.zst" || continue
        [[ $(so "$C/oud.zst") == "$nodig" ]] || continue
        curl -fsSL "$A/$f.sig" -o "$C/oud.zst.sig"; pacman-key --verify "$C/oud.zst.sig" "$C/oud.zst"
        mv "$C/oud.zst" "$W/repo/$f"; kpm="$W/repo/$f"; (cd "$W/repo" && repo-add -q nova.db.tar.gz "$f")
        echo "Vastgezet op de live-stick: $f"; touch "$W/kpmcore-vast"; break
    done
    [[ -n $kpm ]] || { echo "FOUT: geen kpmcore gevonden die past bij $nodig."; exit 1; }
fi
cp "$cala" "$W/repo/reserve-cachyos-calamares.pkg.tar.zst"; cp "$kpm" "$W/repo/reserve-kpmcore.pkg.tar.zst"

step "CachyOS-profiel ophalen en omzetten"
COMMIT=${NOVA_UPSTREAM:-$(cat "$SRC/iso/UPSTREAM_COMMIT")}
git clone -q https://github.com/CachyOS/CachyOS-Live-ISO.git "$W/profiel"
git -C "$W/profiel" checkout -q "$COMMIT"
python3 "$W/iso/apply.py" "$W/profiel" "$W/repo"

if [[ -e $W/kpmcore-vast ]]; then sed -i '/^partitionmanager$/d' "$W/profiel/archiso/packages_desktop.x86_64"; fi   # hoort bij de nieuwe kpmcore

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
NOVA_CHECK_ONLY=1 NOVA_ROOT="$W/profiel/build/x86_64/airootfs" bash "$SRC/iso/airootfs/usr/local/bin/nova-check-installer"
name="NovaOS-$(date +%Y.%m.%d)-x86_64.iso"
mv "$iso" "$OUT/$name"
(cd "$OUT" && sha256sum "$name" > "$name.sha256")
step "Klaar: $name ($(du -h "$OUT/$name" | cut -f1))"
