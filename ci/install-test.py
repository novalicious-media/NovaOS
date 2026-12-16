#!/usr/bin/env python3
"""Installeert NovaOS volledig op een virtuele schijf en start daarna op vanaf die schijf.
Gebruik: install-test.py <iso> <uitvoermap>   (UEFI, gebruiker nova, wachtwoord alleen voor deze test)"""
import json, os, shutil, socket, subprocess, sys, time
from PIL import Image
iso, out = sys.argv[1], sys.argv[2]; os.makedirs(out, exist_ok=True)
DISK, VARS, SOCK = "/tmp/schijf.qcow2", "/tmp/vars.fd", "/tmp/qmp.sock"
CODE = next(c for c in ("/usr/share/OVMF/OVMF_CODE_4M.fd", "/usr/share/OVMF/OVMF_CODE.fd") if os.path.exists(c))
STAPPEN = {"welkom": 196, "locatie": 301, "toetsenbord": 405, "bootloader": 510, "schijf": 615, "pakketten": 719,
           "gebruiker": 823, "overzicht": 928, "installeren": 1032, "klaar": 1136}
KEYS = {' ': 'spc', '-': 'minus', '=': 'equal', '/': 'slash', '.': 'dot', ',': 'comma', ';': 'semicolon', '\n': 'ret', '\t': 'tab'}
SH = {'|': 'backslash', '&': '7', '~': 'grave_accent', '>': 'dot', '_': 'minus', '(': '9', ')': '0', '"': 'apostrophe', '*': '8'}


class VM:
    def __init__(self, *extra):
        if os.path.exists(SOCK): os.unlink(SOCK)
        self.p = subprocess.Popen(["qemu-system-x86_64", "-enable-kvm", "-cpu", "host", "-m", "8G", "-smp", "4", "-vga", "virtio", "-display", "none",
            "-nic", "user", "-device", "qemu-xhci", "-device", "usb-tablet", "-qmp", f"unix:{SOCK},server,nowait",
            "-drive", f"file={DISK},if=virtio,format=qcow2,cache=unsafe", "-drive", f"if=pflash,format=raw,readonly=on,file={CODE}",
            "-drive", f"if=pflash,format=raw,file={VARS}", *extra])
        time.sleep(3); self.s = socket.socket(socket.AF_UNIX); self.s.connect(SOCK); self.f = self.s.makefile("rw")
        self.f.readline(); self.q("qmp_capabilities")

    def q(self, c, **a):
        self.f.write(json.dumps({"execute": c, "arguments": a}) + "\n"); self.f.flush()
        while True:
            r = json.loads(self.f.readline())
            if "return" in r or "error" in r: return r

    def shot(self, name=None):
        self.q("screendump", filename="/tmp/s.ppm"); time.sleep(.4); im = Image.open("/tmp/s.ppm").convert("RGB")
        if name: im.save(f"{out}/{name}.png"); print("foto", name, flush=True)
        return im

    def key(self, *k):
        self.q("send-key", keys=[{"type": "qcode", "data": x} for x in k]); time.sleep(.15)

    def type(self, t):
        for c in t:
            if c in SH: self.key("shift", SH[c])
            elif c.isupper(): self.key("shift", c.lower())
            else: self.key(KEYS.get(c, c))

    def click(self, x, y):
        pos = [{"type": "abs", "data": {"axis": a, "value": int(v)}} for a, v in (("x", x*32767/1280), ("y", y*32767/800))]
        self.q("input-send-event", events=pos); time.sleep(.3)
        for d in (True, False):
            self.q("input-send-event", events=[{"type": "btn", "data": {"down": d, "button": "left"}}]); time.sleep(.15)

    def stop(self):
        self.p.terminate(); self.p.wait()


def rood(p): return p[0] > 170 and p[1] < 45 and p[2] < 70


def bureaublad(im):
    r, g, b = im.crop((1000, 480, 1280, 780)).resize((1, 1), Image.BOX).getpixel((0, 0))
    return r > 50 and r > 3*g


def stap(im):
    """Welke stap licht rood op in de balk onder in het installatieprogramma?"""
    for naam, x in STAPPEN.items():
        if im.size == (1280, 800) and any(all(rood(im.getpixel((x+dx, y))) for dx in (-30, 30)) and im.getpixel((x+45, y)) != im.getpixel((x-30, y)) or
               all(rood(im.getpixel((x+dx, y+k))) for dx in (-28, 28) for k in (-8, 8)) for y in range(660, 793, 3)):
            return naam


def wacht(vm, doel, sec, foto=0):
    t0 = laatst = time.time(); n = 0
    while time.time() - t0 < sec:
        im = vm.shot(); s = stap(im)
        if s == doel: return True
        if foto and time.time() - laatst > foto:
            n += 1; laatst = time.time(); im.save(f"{out}/{doel}-wacht-{n:02d}.png"); print(f"  {int(time.time()-t0)} s, stap: {s}", flush=True)
        time.sleep(3)
    vm.shot(f"FOUT-{doel}"); sys.exit(f"Stap '{doel}' niet bereikt (nu: {stap(vm.shot())}).")


subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", DISK, "60G"], check=True); shutil.copy(CODE.replace("CODE", "VARS"), VARS)
vm = VM("-cdrom", iso)
for _ in range(60):      # wachten op het bureaublad
    time.sleep(5); im = vm.shot()
    if im.size == (1280, 800) and bureaublad(im): break
else: vm.shot("FOUT-bureaublad"); sys.exit("Geen bureaublad.")
time.sleep(25); vm.shot("10-bureaublad"); vm.key("ret"); wacht(vm, "welkom", 240, 60); time.sleep(3)
for s in ("locatie", "toetsenbord", "bootloader", "schijf"):
    vm.key("alt", "n"); wacht(vm, s, 60); time.sleep(2)
time.sleep(5); vm.click(105, 257); time.sleep(4); vm.shot("20-schijf"); vm.key("alt", "n"); wacht(vm, "pakketten", 60); time.sleep(6); vm.shot("30-pakketten")
vm.key("alt", "n"); wacht(vm, "gebruiker", 60); time.sleep(3)
vm.type("Nova"); vm.key("tab"); vm.key("tab"); vm.key("tab"); vm.type("Nova-test-2026"); vm.key("tab"); vm.type("Nova-test-2026"); time.sleep(2); vm.shot("40-gebruiker")
vm.key("alt", "n"); wacht(vm, "overzicht", 40); time.sleep(3); vm.shot("50-overzicht")
vm.key("alt", "i"); time.sleep(4); vm.shot("51-bevestigen"); vm.key("ret"); wacht(vm, "installeren", 40)
wacht(vm, "klaar", 3600, 150); time.sleep(5); vm.shot("60-klaar"); vm.stop()

print("Opstarten vanaf de schijf", flush=True); vm = VM()
for i in range(1, 9): time.sleep(12); vm.shot(f"70-start-{i}")
vm.type("Nova-test-2026\n")
for i in range(1, 5): time.sleep(20); vm.shot(f"80-aangemeld-{i}")
vm.key("ctrl", "alt", "t"); time.sleep(10)
vm.type("clear; fastfetch; nova-mode status; nova-detect; pacman -Q nova-desktop steam waydroid umu-launcher; systemctl --failed | cat\n"); time.sleep(12); vm.shot("90-systeem")
vm.type("exit\n"); time.sleep(3); vm.key("meta_l"); time.sleep(6); vm.shot("91-menu"); vm.stop()
