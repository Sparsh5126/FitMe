"""Generates the FitMe mark: a lowercase f whose crossbar is a dumbbell.

The f is the brand initial; the dumbbell is the app's mascot and the object
behind its Efficiency levels. Built from strokes on a 100-unit grid.
"""
from pathlib import Path

OUT = Path(__file__).parent

STEM_W = 15          # f stem / hook stroke
BAR_W = 7            # dumbbell handle
BAR_Y = 47

# Elements in mark space (viewBox 0 0 100 100), each drawn in currentColor.
ELEMENTS = [
    # stem + hook: rises, then curls right
    f'<path d="M47 88 V38 Q47 14 72 14" fill="none" stroke="currentColor" '
    f'stroke-width="{STEM_W}" stroke-linecap="round"/>',
    # handle
    f'<line x1="30" y1="{BAR_Y}" x2="64" y2="{BAR_Y}" stroke="currentColor" '
    f'stroke-width="{BAR_W}" stroke-linecap="butt"/>',
    # inner plates
    f'<rect x="22" y="{BAR_Y - 13}" width="9" height="26" rx="3.5" fill="currentColor"/>',
    f'<rect x="63" y="{BAR_Y - 13}" width="9" height="26" rx="3.5" fill="currentColor"/>',
    # outer plates
    f'<rect x="16.5" y="{BAR_Y - 8.5}" width="7" height="17" rx="2.5" fill="currentColor"/>',
    f'<rect x="70.5" y="{BAR_Y - 8.5}" width="7" height="17" rx="2.5" fill="currentColor"/>',
]


def inner():
    return "".join(ELEMENTS)


def mark_svg(color="#FF9500", size=100):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" '
            f'width="{size}" height="{size}" style="color:{color}" color="{color}">'
            f'{inner()}</svg>')


def icon_svg():
    """App icon: white mark on FitMe orange."""
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" '
            'width="1024" height="1024" color="#FFFFFF">'
            '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#FFA21F"/><stop offset="1" stop-color="#FF8A00"/>'
            '</linearGradient></defs><rect width="1024" height="1024" fill="url(#g)"/>'
            '<g transform="translate(512 512) scale(7.2) translate(-47 -51)">'
            f'{inner()}</g></svg>')


def foreground_svg():
    """Android adaptive-icon foreground: white mark on transparent, sized to
    sit inside the 66/108 safe circle after flutter_launcher_icons adds
    its 16% inset (7.9 x 0.68 = ~5.4 effective)."""
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" '
            'width="1024" height="1024" color="#FFFFFF">'
            '<g transform="translate(512 512) scale(7.9) translate(-47 -51)">'
            f'{inner()}</g></svg>')


if __name__ == "__main__":
    (OUT / "fitme-icon-foreground.svg").write_text(foreground_svg(), encoding="utf-8")
    (OUT / "fitme-mark.svg").write_text(mark_svg(), encoding="utf-8")
    (OUT / "fitme-mark-ink.svg").write_text(mark_svg("#1C1C1E"), encoding="utf-8")
    (OUT / "fitme-mark-white.svg").write_text(mark_svg("#FFFFFF"), encoding="utf-8")
    (OUT / "fitme-app-icon.svg").write_text(icon_svg(), encoding="utf-8")
    old = OUT / "mark_paths.txt"
    if old.exists():
        old.unlink()
    print("ok")
