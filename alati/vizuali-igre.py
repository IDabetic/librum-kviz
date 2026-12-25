"""Vizuali za prodavnice u jeziku police. Upotreba iz korena: python3 alati/vizuali-igre.py appstore|ipad|play
Ulaz: mobile/snimci/iphone-igre ili android-igre. Izlaz: mobile/snimci/vizuali/<prodavnica>-igre/NN.png"""
import glob, os, subprocess, sys
from PIL import Image
K = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CILJ = sys.argv[1]
W, H = {'appstore': (1320, 2868), 'ipad': (2064, 2752), 'play': (1080, 1920)}[CILJ]
ULAZ = f"{K}/mobile/snimci/{dict(appstore='iphone', ipad='ipad', play='android')[CILJ]}-igre"
IZLAZ = f'{K}/mobile/snimci/vizuali/{CILJ}-igre'
T, B = '#14152B', '#FFFFFF'
# (ekran, naslov, podnaslov, pozadina, slova, daska)
PANELI = [
    ('pocetna', 'Cela polica igara', 'Preko 30 igara na srpskom', '#F4B90A', T, T),
    ('mafija', 'Ko je mafija?', 'Telefon deli uloge, grad glasa', '#1B1838', B, '#F4B90A'),
    ('skejter', 'Do krova!', 'Od biblioteke do svemira', '#D2441F', B, T),
    ('neljutise', 'Ne ljuti se, čoveče', 'Sa moćima, karticama i pitanjima', '#8FCBFF', T, T),
    ('brodovi', 'Potopi im flotu', 'Radar, torpedo i mine', '#F9D8B0', T, T),
    ('osvajanje', 'Osvoji svet znanjem', 'Svaka bitka je pitanje', '#16503C', B, '#F4B90A'),
    ('mozgalice', 'Izvuci knjigu', 'Četiri mozgalice, po sto nivoa', '#5A45C4', B, T),
    ('agent', 'Jedna reč, dva tima', 'Dvostruki agent za 4 do 10 igrača', '#F4B90A', T, T),
    ('neboder', 'Koliko visoko?', 'Sprat na sprat, dok se njiše', '#F07A5A', T, T),
    ('reci', 'Reč po reč', 'Šest novih zagonetki svaki dan', '#1B7A55', B, T),
]
# Na iPadu samo ekrani koji su tamo i snimljeni za prikaz; Play prima najviše osam.
IPAD = ('pocetna', 'mafija', 'skejter', 'neljutise', 'brodovi', 'mozgalice', 'agent')
PANELI = {'appstore': PANELI, 'ipad': [p for p in PANELI if p[0] in IPAD], 'play': PANELI[:8]}[CILJ]
R = .3 if CILJ == 'ipad' else 1  # tablet ima manje zaobljene ivice i nema izrez
LJUSKA = glob.glob(os.path.expanduser('~/Library/Caches/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell'))[0]
os.makedirs(IZLAZ, exist_ok=True)
tel = W * {'appstore': .80, 'ipad': .80, 'play': .69}[CILJ]
slovo = .098 if CILJ == 'ipad' else .142
for n, (ekran, naslov, pod, boja, slova, daska) in enumerate(PANELI, 1):
    sirina, visina = Image.open(f'{ULAZ}/{ekran}.png').size
    html = f'''<meta charset=utf-8><style>*{{margin:0;box-sizing:border-box}}body{{width:{W}px;height:{H}px;background:{boja};color:{slova};font-family:-apple-system,system-ui;position:relative;overflow:hidden}}
h1{{font-size:{W*slovo}px;line-height:.94;font-weight:800;letter-spacing:-.05em;padding:{H*.052}px {W*.07}px 0;text-wrap:balance}}p{{font-size:{W*slovo*.36}px;font-weight:600;letter-spacing:-.02em;padding:{W*.03}px {W*.07}px 0}}
.t{{position:absolute;left:50%;top:{H*(.245 if CILJ=='appstore' else .29)}px;width:{tel}px;margin-left:-{tel/2}px;background:#0B0B14;padding:{W*.017}px;border-radius:{tel*.155*R}px;box-shadow:0 {W*.03}px {W*.07}px rgba(0,0,0,.28)}}.t img{{display:block;width:100%;aspect-ratio:{sirina}/{visina};border-radius:{tel*.135*R}px}}
.o{{position:absolute;left:50%;top:{tel*.045}px;transform:translateX(-50%);background:#0B0B14;border-radius:99px;{'width:29%;height:'+str(tel*.082)+'px' if CILJ=='appstore' else f'width:{tel*.045}px;height:{tel*.045}px'}}}
.d{{position:absolute;left:0;right:0;bottom:0;height:{H*.034}px;background:{daska}}}</style><h1>{naslov}</h1><p>{pod}</p><div class=t><img src="file://{ULAZ}/{ekran}.png">{'' if CILJ == 'ipad' else '<div class=o></div>'}</div><div class=d></div>'''
    put = f'{IZLAZ}/tmp.html'; open(put, 'w').write(html); iz = f'{IZLAZ}/{n:02}.png'
    subprocess.run([LJUSKA, '--allow-file-access-from-files', '--hide-scrollbars', f'--window-size={W},{H}', f'--screenshot={iz}', 'file://' + put], check=True, capture_output=True, stdin=subprocess.DEVNULL)
    Image.open(iz).convert('RGB').save(iz); assert Image.open(iz).size == (W, H)
os.remove(f'{IZLAZ}/tmp.html')
