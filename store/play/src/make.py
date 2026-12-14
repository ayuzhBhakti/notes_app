#!/usr/bin/env python3
"""Builds the Play feature graphic and phone screenshots (Hindi and English).

    python3 store/play/src/make.py

Real app captures are in ../raw (720x1600, from the test phone); Chrome lays
them out and sips drops the alpha channel Play refuses. Only the app's own
screens are shown, with the phone's status and navigation bars cropped off.
"""
import pathlib, subprocess, tempfile
HERE = pathlib.Path(__file__).resolve().parent
PLAY, ROOT = HERE.parent, HERE.parents[2]
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
SPARK = 'M50,0C54,42 58,46 100,50C58,54 54,58 50,100C46,58 42,54 0,50C42,46 46,42 50,0Z'
LOGO = (ROOT / 'tool/app_icon/ghar_ai/c_letter.svg').as_uri()

CSS = '''
%s
*{box-sizing:border-box;margin:0}body{font-family:P,sans-serif;overflow:hidden}
.c{position:relative;width:1080px;height:1920px;overflow:hidden}
.violet{background:linear-gradient(150deg,#8B4DF5,#3F1787);color:#fff}
.cream{background:#FFF6E3;color:#2A1060}
.amber{background:linear-gradient(160deg,#FFDF7A,#FBA518);color:#2A1060}
.grid:before{content:"";position:absolute;inset:0;opacity:.13;background-image:linear-gradient(currentColor 2px,transparent 2px),linear-gradient(90deg,currentColor 2px,transparent 2px);background-size:90px 90px;background-position:44px 44px}
h1{position:absolute;left:72px;right:72px;top:92px;font-weight:700;font-size:92px;line-height:1.16;letter-spacing:-2px}
.hi h1{letter-spacing:0;line-height:1.3;font-size:88px;top:80px}
p{position:absolute;left:72px;right:72px;top:332px;font-weight:500;font-size:40px;line-height:1.4;opacity:.92}
.hi p{top:336px}
.ph{position:absolute;background:#150930;border-radius:74px;padding:16px;box-shadow:0 50px 90px #1a064455}
.ph div{border-radius:58px;overflow:hidden;position:relative;background:#FDF7FF}
.ph img{position:absolute;left:0;width:100%%}
svg.s{position:absolute}
''' % ''.join(f"@font-face{{font-family:P;font-weight:{w};src:url({(ROOT/'assets/fonts'/f'Poppins-{n}.ttf').as_uri()})}}"
              for w, n in ((400, 'Regular'), (500, 'Medium'), (600, 'SemiBold'), (700, 'Bold')))

def phone(shot, left, top, width, height, crop=45, rot=0):
    """A capture in a frame. `crop` is the first row of the capture shown."""
    inner = width - 32
    k = inner / 720
    assert height - 32 <= (1508 - crop) * k + 1, (shot, 'shows the navigation bar')
    return (f'<div class="ph" style="left:{left}px;top:{top}px;width:{width}px;height:{height}px;transform:rotate({rot}deg)">'
            f'<div style="height:100%"><img src="{(PLAY/"raw"/(shot+".png")).as_uri()}" style="top:{-crop*k}px"></div></div>')

def spark(x, y, size, color='#FFC83D'):
    return f'<svg class="s" style="left:{x}px;top:{y}px" width="{size}" viewBox="0 0 100 100"><path fill="{color}" d="{SPARK}"/></svg>'

def cards(L):
    en = L == 'en'
    t = lambda e, h: e if en else h
    return [
     ('01_plan', 'violet grid', t('Your plot.<br>Your house plan.', 'आपका प्लॉट।<br>आपके घर का नक्शा।'), t('Every room with its name and size', 'हर कमरा, नाम और साइज़ के साथ'),
      phone(f'plan_{L}_top', 130, 470, 820, 1330) + spark(868, 396, 150)),
     ('02_form', 'cream', t('Just enter<br>your plot size', 'बस प्लॉट का<br>साइज़ लिखें'), t('Choose floors, quality and what to build', 'मंज़िलें, क्वालिटी और काम चुनें'),
      phone(f'form_{L}', 130, 470, 820, 1330) + spark(46, 1560, 130)),
     ('03_cost', 'amber', t('Know what it<br>could cost', 'जानें, अंदाज़न<br>कितना खर्चा'), t('An estimated total, with a range', 'कुल अंदाज़ा, कम से ज़्यादा की रेंज के साथ'),
      phone(f'cost_{L}_top', 130, 470, 820, 1490) + spark(880, 1590, 130, '#fff')),
     ('04_breakdown', 'violet', t('See where the<br>money goes', 'पैसा कहां लगेगा,<br>पूरा हिसाब'), t('Cement, steel, labour and more', 'सीमेंट, सरिया, मज़दूरी और बाकी सब'),
      phone(f'cost_{L}_bot', 130, 470, 820, 1330, 178) + spark(44, 1640, 120)),
     ('05_floors', 'cream grid', t('A plan for<br>every floor', 'हर मंज़िल का<br>अलग नक्शा'), t('From ground floor up to G+3', 'ग्राउंड फ़्लोर से G+3 तक'),
      phone(f'plan_{L}_top', 60, 480, 620, 985, 45, -4) + phone(f'floor1_{L}', 400, 860, 620, 985, 45, 4) + spark(790, 590, 170)),
     ('06_history', 'violet grid', t('Saved. Ready<br>to share.', 'सेव रहे,<br>कभी भी भेजें'), t('Open your plans again any time', 'अपने नक्शे कभी भी दोबारा खोलें'),
      phone(f'hist_{L}', 130, 470, 820, 1490) + spark(880, 396, 130)),
     ('07_language', 'amber', t('In Hindi<br>or English', 'हिंदी में भी,<br>अंग्रेज़ी में भी'), t('Switch any time in Settings', 'सेटिंग्स में कभी भी बदलें'),
      phone(f'cost_{"hi" if en else "en"}_top', 400, 480, 620, 985, 45, 4) + phone(f'cost_{L}_top', 60, 860, 620, 985, 45, -4) + spark(120, 620, 170, '#fff')),
    ]

def feature(L):
    h = 'House plan and cost,<br>from your plot size' if L == 'en' else 'प्लॉट के साइज़ से<br>घर का नक्शा और खर्चा'
    return f'''<div class="violet grid" style="position:relative;width:1024px;height:500px;overflow:hidden">
<img src="{LOGO}" style="position:absolute;left:56px;top:104px;width:108px;border-radius:26px;box-shadow:0 10px 30px #1a064466">
<div style="position:absolute;left:184px;top:122px;font-weight:700;font-size:50px;letter-spacing:-1px">Ghar AI</div>
<div style="position:absolute;left:56px;top:250px;font-weight:600;font-size:{42 if L=='en' else 44}px;line-height:1.36">{h}</div>
<div style="position:absolute;left:632px;top:28px;width:350px;height:438px;overflow:hidden;border-radius:26px;transform:rotate(6deg);background:#fff;box-shadow:0 30px 70px #12043a88">
<img src="{(PLAY/'raw'/f'plan_{L}_top.png').as_uri()}" style="position:absolute;width:390px;left:-20px;top:-220px"></div>
{spark(560,52,96)}</div>'''

def render(body, lang, size, out):
    with tempfile.TemporaryDirectory() as tmp:
        page, png, jpg = (pathlib.Path(tmp) / n for n in ('p.html', 'p.png', 'p.jpg'))
        page.write_text(f'<!doctype html><html lang="{lang}"><meta charset="utf-8"><style>{CSS}</style><body class="{lang}">{body}', encoding='utf-8')
        subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                        '--force-device-scale-factor=1', f'--window-size={size[0]},{size[1]}', f'--screenshot={png}', page.as_uri()],
                       check=True, capture_output=True)
        subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '92', png, '--out', out], check=True, capture_output=True)

for L in ('en', 'hi'):
    render(feature(L), L, (1024, 500), PLAY / L / 'feature_graphic.jpg')
    for name, bg, h1, p, body in cards(L):
        render(f'<div class="c {bg}"><h1>{h1}</h1><p>{p}</p>{body}</div>', L, (1080, 1920), PLAY / L / f'{name}.jpg')
print('done')
