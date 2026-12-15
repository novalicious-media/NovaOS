#!/usr/bin/env python3
"""Maakt de glazen paneel-SVG's van de NovaOS Plasma-stijl. Gebruik: plasma_glass.py <map van de stijl> [dicht]
Randen zijn gevulde vormen en geen lijnen: Plasma meet lijnen te breed, wat naadjes geeft."""
import os, sys
T = sys.argv[1]
DICHT = len(sys.argv) > 2          # tweede argument: maak de dichte variant zonder glas

def frame(r, op, rim, margin, w=64):
    S, b, i = 2*r+w, r+w, r-1
    shape = {
        'topleft': f'M0 {r}A{r} {r} 0 0 1 {r} 0V{r}Z', 'topright': f'M{b} 0A{r} {r} 0 0 1 {S} {r}H{b}Z',
        'bottomleft': f'M0 {b}H{r}V{S}A{r} {r} 0 0 1 0 {b}Z', 'bottomright': f'M{b} {b}H{S}A{r} {r} 0 0 1 {b} {S}Z',
        'top': f'M{r} 0H{b}V{r}H{r}Z', 'bottom': f'M{r} {b}H{b}V{S}H{r}Z', 'left': f'M0 {r}H{r}V{b}H0Z',
        'right': f'M{b} {r}H{S}V{b}H{b}Z', 'center': f'M{r} {r}H{b}V{b}H{r}Z'}
    edge = {
        'topleft': f'M0 {r}A{r} {r} 0 0 1 {r} 0V1A{i} {i} 0 0 0 1 {r}Z', 'topright': f'M{b} 0A{r} {r} 0 0 1 {S} {r}H{S-1}A{i} {i} 0 0 0 {b} 1Z',
        'bottomleft': f'M0 {b}A{r} {r} 0 0 0 {r} {S}V{S-1}A{i} {i} 0 0 1 1 {b}Z', 'bottomright': f'M{b} {S}A{r} {r} 0 0 0 {S} {b}H{S-1}A{i} {i} 0 0 1 {b} {S-1}Z',
        'top': f'M{r} 0H{b}V1H{r}Z', 'bottom': f'M{r} {S-1}H{b}V{S}H{r}Z', 'left': f'M0 {r}H1V{b}H0Z', 'right': f'M{S-1} {r}H{S}V{b}H{S-1}Z'}
    body = ''
    for k, p in shape.items():
        body += f'<g id="{k}"><path d="{p}" class="ColorScheme-Background" fill="currentColor" fill-opacity="{op}"/>'
        if k in edge:
            top = k.startswith('top')
            body += f'<path d="{edge[k]}" fill="{"#ff6b74" if top else "#ffffff"}" fill-opacity="{rim if top else rim*.3:.3f}"/>'
        body += '</g>\n'
    mask = ''.join(f'<path id="mask-{k}" d="{p}" fill="#000"/>' for k, p in shape.items())
    hints = ''.join(f'<rect id="hint-{s}-margin" x="{n*20}" width="{margin}" height="{margin}" fill="#f0f"/>' for n, s in enumerate(('top', 'bottom', 'left', 'right')))
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{S+130}" height="{2*S+30}" viewBox="0 0 {S+130} {2*S+30}">
<defs><style type="text/css" id="current-color-scheme">.ColorScheme-Text{{color:#f0f0f3}}.ColorScheme-Background{{color:#121114}}.ColorScheme-Highlight{{color:#e5132b}}</style></defs>
{body}<g transform="translate(0 {S+20})">{mask}</g>
<g transform="translate({S+20} 0)">{hints}<rect id="hint-stretch-borders" x="90" width="6" height="6" fill="#f0f"/></g></svg>
'''

#                           straal dekking: dicht, glas   rand  marge
PARTS = {'widgets/panel-background': (14, .96, .42, .60, 6), 'dialogs/background': (16, .97, .58, .60, 8),
         'widgets/tooltip': (10, .97, .74, .50, 8), 'widgets/background': (16, .92, .55, .50, 12)}
for name, (r, solid, glass, rim, mg) in PARTS.items():
    for base, op in (('', solid), ('translucent/', glass), ('solid/', 1), ('opaque/', 1)):
        if DICHT:
            op = 1
        p = f'{T}/{base}{name}.svg'
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, 'w').write(frame(r, op, rim if base else rim*.8, mg))
