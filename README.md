# NovaOS

Een snelle desktop-Linux in zwart en rood, gebouwd op [CachyOS](https://cachyos.org) en Arch Linux.

![NovaOS-bureaublad](docs/bureaublad.jpg)

## De ISO bouwen

**Op Windows** (Docker Desktop nodig, ongeveer 40 GB vrije schijfruimte): klik met rechts op `bouw.ps1` en kies *Uitvoeren met PowerShell*.

**Op Linux** (Docker of Podman): `./bouw.sh`

**Via GitHub**: zet deze map in een repository met de hoofdtak `main`, open *Actions > NovaOS ISO > Run workflow* en download daarna *NovaOS-ISO*. GitHub start de ISO ook in een virtuele pc (UEFI en BIOS) en bewaart de schermafdrukken. Gebruik een openbare repository: de ISO is te groot voor de gratis opslag van een privérepository.

De ISO komt in de map `uit`. Reken op 30 tot 90 minuten.

## Installeren

1. Zet de ISO op een USB-stick van 8 GB of meer, bijvoorbeeld met balenaEtcher of Rufus (DD-modus).
2. Zet Secure Boot uit en start op vanaf de stick.
3. Kies *Eerst uitproberen* of *NovaOS installeren*. Installeren heeft internet nodig.

Probeer een nieuwe ISO eerst in een virtuele machine of op een testpc. De installatie kan een schijf wissen.

## Wat erin zit

| Onderdeel | Uitleg |
|---|---|
| Bureaublad | KDE Plasma op Wayland met glazen bovenbalk en dock |
| Vier standen | Normaal, Gaming, Zuinig, Minimaal; rechtsboven of met `nova-mode gaming` |
| Automatische keuze | Pc's met minder dan 4 GB geheugen of zonder videodriver starten in Minimaal |
| Snelheid | CachyOS-kernel en pakketten die bij de installatie op je processor worden afgestemd |
| Windows-programma's | Dubbelklik op `.exe` of `.msi`; draait via Proton |
| Android-apps | Dubbelklik op `.apk`; draait via Waydroid |
| Console-sessie | Keuze bij de installatie: start direct in Steam Big Picture, voor een pc aan de tv |

## Wat niet kan

- Games met anticheat in de Windows-kernel, zoals Valorant en Fortnite.
- Sommige Windows-programma's, waaronder de nieuwste Microsoft Office en Adobe-apps.
- Android met videoversnelling op NVIDIA-kaarten.
- Mac-apps.

## Aanpassen

| Wat | Waar |
|---|---|
| Kleuren | `packages/nova-desktop/files/usr/share/color-schemes/NovaOS.colors` |
| Glas en randen | `tools/plasma_glass.py` |
| Achtergrond | `tools/wallpaper.py` |
| Indeling van balk en dock | `packages/nova-desktop/files/usr/share/plasma/look-and-feel/org.novaos.desktop/contents/layouts/` |
| Programma's bij installatie | `iso/airootfs/usr/share/novaos-installer/netinstall-nova.yaml` |
| Programma's op de live-stick | `iso/apply.py` |

Lukt de bouw later niet meer doordat CachyOS iets heeft gewijzigd, probeer dan `NOVA_UPSTREAM=master ./bouw.sh`.

## Licentie

GPL-3.0-or-later. Het ISO-profiel en het installatieprogramma komen van CachyOS (GPL-3.0). NovaOS is geen officieel product van CachyOS, Arch Linux of KDE.
