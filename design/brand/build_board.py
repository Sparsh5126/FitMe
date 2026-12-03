"""Builds brand-board.html (3x3 FitMe identity overview) from the mark in build_mark.py.

Render to PNG:  msedge --headless --screenshot=brand-board.png
                --window-size=1600,1000 brand-board.html
"""
from pathlib import Path

from build_mark import inner

OUT = Path(__file__).parent
SYMBOL = f'<symbol id="m" viewBox="0 0 100 100">{inner()}</symbol>'


def mark(size, color, extra=""):
    return (f'<svg width="{size}" height="{size}" style="color:{color};{extra}">'
            f'<use href="#m"/></svg>')


TILE = "background:linear-gradient(#FFA21F,#FF8A00);display:flex;align-items:center;justify-content:center"
MONO = "font-family:'JetBrains Mono',monospace;font-weight:500"

PANELS = [
    # 1 cover
    f'''<div class="p light center" style="gap:26px">
  {mark(132, '#FF9500')}
  <div><div class="word" style="font-size:92px">Fit<b>Me</b></div>
  <div style="font-size:15px;color:#6b6b70;margin-top:10px;font-weight:500">Macros and training, on your phone.</div></div>
  <span class="lbl">Primary lockup</span><span class="no">01</span></div>''',
    # 2 construction
    f'''<div class="p center">
  <svg width="250" height="250" viewBox="-6 -6 112 112" style="overflow:visible">
    <g fill="none" stroke="#3a3a40" stroke-width=".35">
      <path d="M-6 0H106M-6 25H106M-6 75H106M-6 100H106M0 -6V106M25 -6V106M75 -6V106M100 -6V106" stroke="#2c2c31"/>
      <line x1="-6" y1="47" x2="106" y2="47"/><line x1="47" y1="-6" x2="47" y2="106"/>
      <circle cx="72" cy="38" r="24"/></g>
    <g style="color:#FF9500;opacity:.92"><use href="#m"/></g>
    <g font-family="JetBrains Mono" font-size="4.2" fill="#c7c7cc">
      <text x="58" y="98">stem · f</text><text x="62" y="66">dumbbell · crossbar</text><text x="76" y="8">hook r24</text></g>
  </svg>
  <span class="lbl">Initial × dumbbell</span><span class="no">02</span></div>''',
    # 3 app icon
    f'''<div class="p" style="background:linear-gradient(160deg,#2a2a2e,#18181b)">
  <div style="display:flex;gap:18px;align-items:flex-end;justify-content:center;margin-top:28px">
    <div style="text-align:center"><div style="width:112px;height:112px;border-radius:26px;{TILE};box-shadow:0 10px 30px rgba(255,149,0,.25)">{mark(70, '#fff')}</div>
      <div style="font-size:12px;margin-top:9px;color:#d1d1d6">FitMe</div></div>
    <div style="width:64px;height:64px;border-radius:15px;{TILE};margin-bottom:26px">{mark(40, '#fff')}</div>
    <div style="width:40px;height:40px;border-radius:10px;{TILE};margin-bottom:26px">{mark(25, '#fff')}</div>
    <div style="width:40px;height:40px;border-radius:50%;background:#fff;display:flex;align-items:center;justify-content:center;margin-bottom:26px">{mark(26, '#FF9500')}</div>
  </div>
  <span class="lbl">App icon · 1024 → 40 px</span><span class="no">03</span></div>''',
    # 4 tagline
    f'''<div class="p orange" style="display:flex;flex-direction:column;justify-content:center">
  {mark(230, 'rgba(255,255,255,.14)', 'position:absolute;right:-60px;top:-40px')}
  <div class="word" style="font-size:62px;letter-spacing:-.03em;position:relative">Log it.<br>Lift it.</div>
  <div style="font-size:14px;margin-top:14px;font-weight:500;opacity:.9;position:relative">Ten seconds for what you eat and what you train.</div>
  <span class="lbl">Brand line</span><span class="no">04</span></div>''',
    # 5 colour
    f'''<div class="p" style="display:flex;flex-direction:column;gap:10px">
  <div style="display:flex;gap:10px;height:122px">
    <div class="sw" style="flex:2;background:#FF9500"><b>FitMe Orange</b><span style="{MONO}">#FF9500</span></div>
    <div class="sw" style="flex:1;background:#1C1C1E;border:1px solid #333"><b>Ink</b><span style="{MONO};color:#aaa">#1C1C1E</span></div>
    <div class="sw" style="flex:1;background:#F2F2F7;color:#1C1C1E"><b>Paper</b><span style="{MONO};color:#777">#F2F2F7</span></div>
  </div>
  <div style="display:flex;gap:10px">
    <div class="mc" style="background:#007AFF">Protein</div>
    <div class="mc" style="background:#34C759">Carbs</div>
    <div class="mc" style="background:#AF52DE">Fat</div>
  </div>
  <span class="lbl">Orange leads · macro hues are data only</span><span class="no">05</span></div>''',
    # 6 type
    '''<div class="p light">
  <div style="display:flex;align-items:baseline;gap:18px">
    <div class="word" style="font-size:118px;letter-spacing:-.06em">Aa</div>
    <div><div style="font-weight:700;font-size:22px">Inter</div>
    <div style="font-size:13px;color:#6b6b70;margin-top:4px">ExtraBold · SemiBold · Regular</div></div></div>
  <div style="font-weight:600;font-size:20px;letter-spacing:-.01em;margin-top:6px;font-feature-settings:'tnum'">142 g protein · 2,180 kcal</div>
  <div style="font-size:13px;color:#6b6b70;margin-top:4px">Tabular figures for every number</div>
  <span class="lbl">Typography</span><span class="no">06</span></div>''',
    # 7 physical
    f'''<div class="p center" style="background:radial-gradient(circle at 50% 40%,#2c2c30,#161618)">
  <div style="width:224px;height:224px;border-radius:50%;background:radial-gradient(circle at 38% 32%,#3a3a3f,#1a1a1c 70%);box-shadow:0 18px 40px rgba(0,0,0,.6),inset 0 0 0 10px #111,inset 0 0 0 12px #2b2b2f;display:flex;align-items:center;justify-content:center;position:relative;margin-top:-14px">
    {mark(150, '#FF9500', 'filter:drop-shadow(0 1px 0 rgba(0,0,0,.6))')}
  </div>
  <span class="lbl">Gym plate · embossed mark</span><span class="no">07</span></div>''',
    # 8 image direction
    f'''<div class="p" style="padding:0;background:#0f0f10">
  <div style="position:absolute;inset:0;background:radial-gradient(circle at 72% 118%,#FF9500 0%,#c2410c 24%,#3b1405 50%,#0f0f10 74%)"></div>
  <div style="position:absolute;inset:0;background-image:radial-gradient(rgba(0,0,0,.55) 1.1px,transparent 1.4px);background-size:6px 6px"></div>
  {mark(330, 'rgba(255,255,255,.07)', 'position:absolute;left:-80px;top:-70px')}
  <div style="position:absolute;left:26px;top:26px">
    <div style="{MONO};font-size:11px;letter-spacing:.14em;color:#ffb35c">06:10 · LEG DAY</div>
    <div class="word" style="font-size:38px;margin-top:10px">Logged in<br>six seconds.</div></div>
  <span class="lbl" style="color:#c7a07a">Image direction · dawn, halftone, warm</span><span class="no" style="color:#c7a07a">08</span></div>''',
    # 9 system detail
    f'''<div class="p light" style="display:flex;flex-direction:column;gap:12px">
  <div style="display:flex;align-items:center;gap:14px;background:#fff;border-radius:12px;padding:12px 14px">
    <svg width="44" height="44" viewBox="0 0 44 44"><circle cx="22" cy="22" r="18" fill="none" stroke="#e5e5ea" stroke-width="6"/>
    <circle cx="22" cy="22" r="18" fill="none" stroke="#FF9500" stroke-width="6" stroke-linecap="round" stroke-dasharray="80 113" transform="rotate(-90 22 22)"/></svg>
    <div><div style="font-weight:700;font-size:16px;font-feature-settings:'tnum'">1,540 <span style="color:#8e8e93;font-weight:500;font-size:13px">/ 2,180 kcal</span></div>
    <div style="font-size:12px;color:#8e8e93">640 left today</div></div></div>
  <div style="display:flex;gap:8px;flex-wrap:wrap">
    <span class="chip" style="background:rgba(0,122,255,.12);color:#0062cc">Protein 112 g</span>
    <span class="chip" style="background:rgba(52,199,89,.14);color:#1f7a3a">Carbs 190 g</span>
    <span class="chip" style="background:rgba(175,82,222,.13);color:#8a35b5">Fat 48 g</span></div>
  <div style="display:flex;gap:8px;align-items:center">
    <span class="chip" style="background:#FF9500;color:#fff;display:flex;align-items:center;gap:6px">{mark(14, '#fff')} Gold Efficiency</span>
    <span class="chip" style="background:#1C1C1E;color:#fff">PR · Bench 62.5 × 8</span></div>
  <span class="lbl">UI system</span><span class="no">09</span></div>''',
]

CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{background:#141416;font-family:Inter,system-ui,sans-serif;color:#fff;width:1600px;height:1000px;padding:28px}
.grid{display:grid;grid-template-columns:1.25fr 1fr 1fr;grid-template-rows:repeat(3,1fr);gap:14px;height:100%}
.p{background:#1E1E21;border-radius:14px;position:relative;overflow:hidden;padding:26px}
.lbl,.no{position:absolute;bottom:16px;font:500 10px 'JetBrains Mono',monospace;letter-spacing:.12em;color:#8E8E93;text-transform:uppercase}
.lbl{left:22px}.no{right:22px}
.light{background:#F2F2F7;color:#1C1C1E}.light .lbl,.light .no{color:#8a8a90}
.orange{background:#FF9500;color:#fff}.orange .lbl,.orange .no{color:rgba(255,255,255,.8)}
.center{display:flex;align-items:center;justify-content:center}
.word{font-weight:800;letter-spacing:-.045em;line-height:1}
.word b{color:#FF9500;font-weight:800}
.sw{border-radius:10px;padding:12px;display:flex;flex-direction:column;justify-content:flex-end;font-size:13px}
.sw span{font-size:11px}
.mc{flex:1;height:30px;border-radius:8px;font:600 11px Inter;display:flex;align-items:center;padding-left:10px}
.chip{font:600 12px Inter;padding:7px 12px;border-radius:99px}
"""

HTML = f"""<!doctype html><html><head><meta charset="utf-8"><title>FitMe Brand Board</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&family=JetBrains+Mono:wght@500&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<svg width="0" height="0" style="position:absolute"><defs>{SYMBOL}</defs></svg>
<div class="grid">{''.join(PANELS)}</div></body></html>"""

if __name__ == "__main__":
    (OUT / "brand-board.html").write_text(HTML, encoding="utf-8")
    print("board written")
