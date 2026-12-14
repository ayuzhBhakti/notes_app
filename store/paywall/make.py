#!/usr/bin/env python3
"""Draws the paywall's square picture (Hindi and English), 1080 x 1080.

    python3 store/paywall/make.py

The house is a drawing of ours; the plan is a real one from the app
(store/play/raw). Upload a JPG and put its link in app_config
paywall_preview_image_url.
"""
import pathlib, subprocess, tempfile
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
FONTS = ''.join(f"@font-face{{font-family:P;font-weight:{w};src:url({(ROOT/'assets/fonts'/f'Poppins-{n}.ttf').as_uri()})}}"
                for w, n in ((400, 'Regular'), (500, 'Medium'), (600, 'SemiBold'), (700, 'Bold')))
SPARK = 'M50,0C54,42 58,46 100,50C58,54 54,58 50,100C46,58 42,54 0,50C42,46 46,42 50,0Z'

def window(x, y, w, h, panes=2):
    bars = ''.join(f'<rect x="{x+w*i/panes-3}" y="{y}" width="6" height="{h}" fill="#5B2BB5"/>' for i in range(1, panes))
    return f'<rect x="{x-8}" y="{y-8}" width="{w+16}" height="{h+16}" rx="6" fill="#5B2BB5"/><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#lit)"/>{bars}'

def tree(x, y, r):
    return f'<rect x="{x-7}" y="{y}" width="14" height="{r*1.5}" fill="#2A1060"/><circle cx="{x}" cy="{y}" r="{r}" fill="#2FB57C"/><circle cx="{x-r*.35}" cy="{y-r*.3}" r="{r*.5}" fill="#58D39C"/>'

# A two-floor family house, seen from the road.
HOUSE = f'''<svg viewBox="0 0 1080 1080" style="position:absolute;inset:0">
<defs><linearGradient id="lit" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9A3"/><stop offset="1" stop-color="#FFB938"/></linearGradient>
<radialGradient id="glow"><stop offset="0" stop-color="#FFD35C" stop-opacity=".75"/><stop offset="1" stop-color="#FFD35C" stop-opacity="0"/></radialGradient></defs>
<circle cx="640" cy="470" r="430" fill="url(#glow)"/>
{tree(196, 640, 74)}{tree(962, 650, 62)}
<rect x="0" y="770" width="1080" height="310" fill="#2A1060"/>
<rect x="300" y="500" width="600" height="272" fill="#FFF6E3"/>
<rect x="300" y="500" width="600" height="20" fill="#E9D6B0"/>
<rect x="380" y="290" width="440" height="212" fill="#fff"/>
<path d="M380,310 L600,214 L820,310Z" fill="#fff"/>
<path d="M350,292 L600,196 L850,292 L850,318 L600,222 L350,318Z" fill="#FBA518"/>
<circle cx="600" cy="268" r="20" fill="url(#lit)" stroke="#5B2BB5" stroke-width="7"/>
{window(436, 340, 104, 96)}{window(650, 340, 120, 96)}
<rect x="284" y="486" width="632" height="18" fill="#5B2BB5"/>
<g stroke="#5B2BB5" stroke-width="7"><path d="M396,444H804"/>{''.join(f'<path d="M{x},444V488"/>' for x in range(400, 805, 33))}</g>
{window(346, 566, 124, 104)}
<rect x="524" y="548" width="104" height="224" rx="6" fill="#7C3AED"/><circle cx="608" cy="664" r="7" fill="#FFD35C"/>
<rect x="692" y="556" width="180" height="216" fill="#3F1787"/>{''.join(f'<rect x="692" y="{y}" width="180" height="5" fill="#5B2BB5"/>' for y in range(590, 770, 36))}
</svg>'''

T = {'hi': ('नक्शा भी, खर्चा भी', 'आपके प्लॉट के हिसाब से', 'अंदाज़न खर्चा', ['सीमेंट', 'सरिया', 'मज़दूरी', 'फ़िनिशिंग']),
     'en': ('Your plan and its cost', 'Made for your plot size', 'Estimated cost', ['Cement', 'Steel', 'Labour', 'Finishing'])}

def page(L):
    head, sub, cost, rows = T[L]
    plan = (ROOT / 'store/play/raw' / f'plan_{L}_top.png').as_uri()
    # Lengths only, no figures: the picture must not go out of date with the rate card.
    bars = ''.join(f'<div style="font-size:25px;margin-top:13px">{r}<div style="height:13px;border-radius:7px;background:#E5D8FF;margin-top:4px"><div style="height:13px;width:{w}%;border-radius:7px;background:#7C3AED"></div></div></div>' for r, w in zip(rows, (48, 56, 78, 62)))
    return f'''<!doctype html><html lang="{L}"><meta charset="utf-8"><style>{FONTS}*{{margin:0;box-sizing:border-box}}body{{font-family:P;overflow:hidden}}</style>
<body><div style="position:relative;width:1080px;height:1080px;overflow:hidden;background:linear-gradient(165deg,#8B4DF5,#4A1A9E)">
<div style="position:absolute;inset:0;opacity:.12;background-image:linear-gradient(#fff 2px,transparent 2px),linear-gradient(90deg,#fff 2px,transparent 2px);background-size:72px 72px"></div>
{HOUSE}
<div style="position:absolute;left:0;right:0;top:44px;text-align:center;color:#fff"><div style="font-weight:700;font-size:72px;line-height:1.25">{head}</div><div style="font-weight:500;font-size:34px;opacity:.95">{sub}</div></div>
<div style="position:absolute;left:56px;top:560px;width:386px;height:482px;border-radius:28px;background:#fff;overflow:hidden;transform:rotate(-5deg);box-shadow:0 26px 60px #12043aaa"><img src="{plan}" style="position:absolute;width:430px;left:-22px;top:-243px"></div>
<div style="position:absolute;right:56px;top:640px;width:400px;border-radius:28px;background:#fff;color:#2A1060;padding:28px 32px 34px;transform:rotate(4deg);box-shadow:0 26px 60px #12043aaa">
<div style="display:flex;align-items:center;gap:16px;font-weight:700;font-size:32px"><span style="width:56px;height:56px;border-radius:50%;background:#FBA518;color:#fff;display:flex;align-items:center;justify-content:center;font-size:34px">₹</span>{cost}</div>{bars}</div>
<svg viewBox="0 0 100 100" width="104" style="position:absolute;left:462px;top:878px"><path fill="#FFC83D" d="{SPARK}"/></svg>
</div>'''

for L in T:
    with tempfile.TemporaryDirectory() as tmp:
        html, png = pathlib.Path(tmp) / 'p.html', pathlib.Path(tmp) / 'p.png'
        html.write_text(page(L), encoding='utf-8')
        subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', '--force-device-scale-factor=1',
                        '--window-size=1080,1080', f'--screenshot={png}', html.as_uri()], check=True, capture_output=True)
        subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '90', png, '--out', HERE / f'paywall_{L}.jpg'], check=True, capture_output=True)
print('done')
