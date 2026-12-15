#!/usr/bin/env python3
"""Tekent de NovaOS-achtergrond: zwart met rode glaslinten. Gebruik: wallpaper.py uit.png [breed hoog]"""
import sys, numpy as np, cv2
out = sys.argv[1]; W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (3840, 2160)
x = np.linspace(-W/H, W/H, W, dtype=np.float32)[None, :]
y = np.linspace(-1, 1, H, dtype=np.float32)[:, None]
img = np.zeros((H, W, 3), np.float32)
# zachte gloed rechtsonder
g = np.exp(-(((x-.9)/1.3)**2 + ((y-.55)/.75)**2))
img += g[..., None]*np.array([.06, .0005, .002], np.float32)
# elk lint: scherpe, oplichtende glasrand boven, uitlopende kleur eronder
#      hoogte helling golf  freq  fase  breedte kleur                 sterkte
for c, s, a, f, p, w, col, k in [
    ( .95, -.30, .16, 1.1, 0.2, .75, (.30, .001, .006), .85),
    ( .62, -.42, .22, 1.35, 1.1, .55, (.60, .003, .012), .80),
    ( .36, -.36, .26, 1.6, 2.0, .42, (.95, .008, .020), .70),
    ( .20, -.46, .19, 1.9, 2.9, .30, (1.1, .020, .030), .55),
    ( .74, -.22, .12, 2.3, 4.2, .24, (.5, .002, .010), .60)]:
    top = c + s*x + a*np.sin(f*x*1.6 + p) + .05*np.sin(3.1*f*x + p*2)
    d = y - top
    thick = w*(.55 + .45*np.sin(x*1.3 + p))
    thick = np.maximum(thick, .05)
    aa = np.clip(d*H/2 + .5, 0, 1)
    body = aa*np.exp(-np.maximum(d, 0)/thick*2.4)
    rim = aa*np.exp(-np.maximum(d, 0)/.006)*(.25 + .75*np.exp(-((x-.55+p*.1)/.8)**2))
    shade = np.clip((x+1.5)/2.2, 0, 1)            # links donker: plek voor iconen
    img *= (1 - .8*aa*np.exp(-np.maximum(d, 0)/.25))[..., None]   # voorste lint dekt achterste deels af
    img += (body*k*shade)[..., None]*np.array(col, np.float32)
    img += (rim*k*.75*shade)[..., None]*np.array([1., .22, .20], np.float32)
img += np.array([.0050, .0042, .0050], np.float32)
img = 1 - np.exp(-img*1.5)
img = np.clip(img, 0, 1)**(1/1.75)*255
rng = np.random.default_rng(7)
img += rng.random((H, W, 1), dtype=np.float32)*1.6 - .8    # tegen kleurbanden
cv2.imwrite(out, np.clip(img, 0, 255).astype(np.uint8)[..., ::-1])
