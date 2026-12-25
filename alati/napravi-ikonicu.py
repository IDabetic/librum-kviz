"""Ikonica Librum igara: jedan crtež, svi formati za iPhone i Android. Pokretanje iz mobile/: python3 ../alati/napravi-ikonicu.py"""
import subprocess, os
from PIL import Image

T = '#14152B'
def knjiga(x, w, h, f, crta):
    y = 800 - h
    return f'<path d="M{x} 800V{y+26}a26 26 0 0 1 26-26h{w-52}a26 26 0 0 1 26 26V800Z" fill="{f}"/>' + ''.join(f'<rect x="{x}" y="{y+d}" width="{w}" height="22" fill="{crta}"/>' for d in (68, 110))
def motiv(tamno=T, polica=T, jedna=False, sirina=(-600, 1700)):
    k = lambda b: '#fff' if jedna else b
    s = knjiga(150, 140, 560, k('#1B7A55'), k('#F4D06A') if not jedna else '#000') + knjiga(302, 122, 470, k('#2D5CC8'), '#000' if jedna else '#fff') + knjiga(436, 134, 610, k('#D2441F'), '#000' if jedna else '#fff')
    s += f'<g transform="rotate(-9 745 690)"><rect x="612" y="536" width="264" height="264" rx="58" fill="#fff"/>' + ''.join(f'<circle cx="{x}" cy="{y}" r="29" fill="{"#000" if jedna else tamno}"/>' for x, y in [(680, 604), (808, 604), (744, 668), (680, 732), (808, 732)]) + '</g>'
    s += f'<rect x="{sirina[0]}" y="800" width="{sirina[1]-sirina[0]}" height="42" fill="{k(polica)}"/>'
    # Jednobojna ikonica čita samo providnost, pa crno mora da postane rupa.
    return f'<mask id="m" maskUnits="userSpaceOnUse" x="-600" y="0" width="2300" height="1024">{s}</mask><rect x="-600" width="2300" height="1024" fill="#fff" mask="url(#m)"/>' if jedna else s
def png(telo, izlaz, n, pozadina=None, t='', providna=True):
    b = f'<rect width="1024" height="1024" fill="{pozadina}"/>' if pozadina else ''
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">{b}<g transform="{t}">{telo}</g></svg>'
    subprocess.run(['rsvg-convert', '-w', str(n), '-h', str(n), '-o', izlaz], input=svg.encode(), check=True)
    if not providna: Image.open(izlaz).convert('RGB').save(izlaz)
    return svg

I, R = 'ios/LibrumKviz/Assets.xcassets/AppIcon.appiconset/', 'android/app/src/main/res/'
VELIKO, ZUTA = 'translate(-106 -92) scale(1.2)', '#F4B90A'
os.makedirs('ikonica', exist_ok=True)
open('ikonica/ikonica.svg', 'w').write(png(motiv(), I + 'ikona-1024.png', 1024, ZUTA, VELIKO, False))
png(motiv(polica=ZUTA), I + 'ikona-1024-tamna.png', 1024, '#1E1550', VELIKO, False)
png(motiv(), 'ikonica/play-512.png', 512, ZUTA, VELIKO, False)
# Android prikazuje krug od 66/108, pa je motiv manji, a polica ide do ivice.
A = 'translate(194 183) scale(.62)'
for d, q in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
    m, n = f'{R}mipmap-{d}/', int(108 * q)
    png(motiv(), m + 'ic_launcher_foreground.png', n, None, A)
    png('', m + 'ic_launcher_background.png', n, ZUTA)
    png(motiv(jedna=True), m + 'ic_launcher_monochrome.png', n, None, A)
    png(motiv(), m + 'ic_launcher.png', int(48 * q), ZUTA, VELIKO)
