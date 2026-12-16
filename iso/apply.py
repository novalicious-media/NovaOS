#!/usr/bin/env python3
"""Zet het live-ISO-profiel van CachyOS om naar NovaOS.
Gebruik: apply.py <CachyOS-Live-ISO-map> <map met nova.db en nova-desktop.pkg.tar.zst>
Elke aanpassing wordt gecontroleerd; past er iets niet meer, dan stopt de bouw met uitleg."""
import re, shutil, sys
from pathlib import Path

up, repo = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
here = Path(__file__).resolve().parent
A = up / "archiso"


def edit(rel, *pairs):
    f = up / rel
    t = f.read_text()
    for pat, rep in pairs:
        t, n = re.subn(pat, rep, t, flags=re.M)
        if not n:
            sys.exit(f"FOUT: in {rel} is dit niet meer te vinden: {pat}")
    f.write_text(t)


# 1. pakketten
p = A / "packages_desktop.x86_64"
names = [x.strip() for x in p.read_text().splitlines() if x.strip() and not x.startswith("#")]
if "cachyos-calamares" not in names:
    sys.exit("FOUT: cachyos-calamares ontbreekt in de pakketlijst")
names = sorted((set(names) - {"cachyos-hello"}) | {"nova-desktop", "kdialog", "fastfetch", "python"})
p.write_text("\n".join(names) + "\n")
edit("archiso/pacman.conf", (r"^\[cachyos\]$", f"[nova]\nSigLevel = Optional TrustAll\nServer = file://{repo}\n\n[cachyos]"))

# 2. bestanden voor de live-omgeving
shutil.copytree(here / "airootfs", A / "airootfs", dirs_exist_ok=True)
pkg = A / "airootfs/opt/novaos/pkg"
pkg.mkdir(parents=True, exist_ok=True)
for n in ("nova-desktop", "reserve-cachyos-calamares", "reserve-kpmcore"):
    shutil.copy(repo / f"{n}.pkg.tar.zst", pkg / f"{n}.pkg.tar.zst")
edit("archiso/airootfs/usr/local/bin/calamares-online.sh",
     (r'^([ \t]*)(sudo cp "/usr/share/calamares/settings_\$\{mode\}\.conf" /etc/calamares/settings\.conf)$',
      r'\1sudo /usr/local/bin/nova-check-installer >> "$log" 2>&1 || { echo "Het installatieprogramma past niet bij deze systeembibliotheken, zie $log" >&2; exit 1; }\n\1\2\n\1sudo /usr/local/bin/nova-patch-installer >> "$log" 2>&1 || { echo "nova-patch-installer mislukt, zie $log" >&2; exit 1; }'))

# 3. naam
edit("archiso/profiledef.sh",
     (r'^iso_name=.*$', 'iso_name="novaos"'), (r'^iso_label="COS_', 'iso_label="NOVAOS_'),
     (r'^iso_publisher=.*$', 'iso_publisher="NovaOS"'), (r'^iso_application=.*$', 'iso_application="NovaOS Live"'),
     (r'^file_permissions=\($', 'file_permissions=(\n  ["/usr/local/bin/nova-live"]="0:0:755"\n  ["/usr/local/bin/nova-patch-installer"]="0:0:755"\n  ["/usr/local/bin/nova-check-installer"]="0:0:755"\n'
                                '  ["/etc/skel/Desktop/novaos-install.desktop"]="0:0:755"'))
edit("util-iso.sh", (r'/cachyos-\$\(date --date', '/novaos-$(date --date'), (r'vars\+=\("cachyos"\)', 'vars+=("novaos")'),
     (r"Welcome to your .*CachyOS.*$", "Welkom bij NovaOS!"),
     (r"^This ISO is based on ArchLinux ISO modified.*$", "NovaOS live. Gebouwd op CachyOS en Arch Linux."))
edit("archiso/grub/grub.cfg", (r'^menuentry "Welcome to CachyOS \$CACHYOS_VERSION', 'menuentry "NovaOS $CACHYOS_VERSION'),
     (r'^menuentry "CachyOS', 'menuentry "NovaOS'))
edit("archiso/syslinux/archiso_head.cfg", (r"^MENU TITLE CachyOS", "MENU TITLE NovaOS"), (r"#9033ccff", "#ffff5a66"))
edit("archiso/syslinux/archiso_sys-linux.cfg", (r"CachyOS", "NovaOS"))
(A / "airootfs/etc/hostname").write_text("novaos\n")
for d in ("grub", "syslinux"):
    shutil.copy(here / "boot/splash.png", A / d / "splash.png")
shutil.copy(here / "boot/splash1.png", A / "syslinux/splash1.png")
print("Profiel omgezet naar NovaOS.")
