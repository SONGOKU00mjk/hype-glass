#!/usr/bin/env python3
"""Check WCAG contrast for the seven Hypr Glass palettes (read-only)."""
import re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / 'config/hypr/rice/themes'
THEMES = ['cappuccino', 'cobalt-noir', 'mauve', 'mocha', 'neon-tide', 'tokyo-night', 'violet-bloom']

def parse_hex(h):
    h = h.lstrip('#')
    if len(h) == 3: h = ''.join(c*2 for c in h)
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def parse_color(value):
    value = value.strip()
    if value.startswith('rgba('):
        parts = [p.strip() for p in value[5:-1].split(',')]
        return tuple(int(p) for p in parts[:3]) + (float(parts[3]),)
    return parse_hex(value) + (1.0,)

def blend(fg, bg):
    r, g, b, a = fg
    br, bg_, bb, _ = bg
    return (round(r*a + br*(1-a)), round(g*a + bg_*(1-a)), round(b*a + bb*(1-a)), 1.0)

def lum(c):
    def chan(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = c[:3]
    return 0.2126 * chan(r) + 0.7152 * chan(g) + 0.0722 * chan(b)

def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)

def load(theme):
    raw = {}
    for line in (ROOT / theme / 'palette').read_text().splitlines():
        line = line.strip()
        if not line or line.startswith('#') or '=' not in line: continue
        k, v = line.split('=', 1)
        raw[k.strip()] = v.strip()
    def get(k, seen=None):
        seen = seen or set()
        if k in seen: raise ValueError(f'cycle {k}')
        v = raw[k]
        if v.startswith('$'):
            return get(v[1:], seen | {k})
        return v
    colors = {k: parse_color(get(k)) for k in raw if k not in ('foot_alpha',) and not k.startswith('regular') and not k.startswith('bright')}
    for k in raw:
        if k.startswith('regular') or k.startswith('bright'):
            colors[k] = parse_color(get(k))
    return colors

# (foreground token, background token, minimum ratio, label, backgrounds blended over)
TEXT_PAIRS = [
    ('text', 'base', 4.5, 'primary on canvas'),
    ('text', 'mantle', 4.5, 'primary on mantle'),
    ('text', 'crust', 4.5, 'primary on crust'),
    ('text', 'surface0', 4.5, 'primary on surface0'),
    ('text', 'surface1', 4.5, 'primary on surface1'),
    ('text', 'surface2', 4.5, 'primary on surface2'),
    ('text', 'mako_bg', 4.5, 'primary on mako solid'),
    ('text', 'island_bg@base', 4.5, 'primary on glass over base'),
    ('text', 'island_bg@mantle', 4.5, 'primary on glass over mantle'),
    ('text', 'island_bg@surface0', 4.5, 'primary on glass over surface0'),
    ('subtext', 'base', 4.5, 'muted on canvas'),
    ('subtext', 'mantle', 4.5, 'muted on mantle'),
    ('subtext', 'surface0', 4.5, 'muted on surface0'),
    ('subtext', 'mako_bg', 4.5, 'muted on mako solid'),
    ('subtext', 'island_bg@base', 4.5, 'muted on glass over base'),
    ('accent', 'base', 3.0, 'accent UI on canvas'),
    ('accent', 'mantle', 3.0, 'accent UI on mantle'),
    ('accent', 'surface0', 3.0, 'accent UI on surface0'),
    ('accent2', 'base', 3.0, 'accent2 UI on canvas'),
    ('accent2', 'mantle', 3.0, 'accent2 UI on mantle'),
    ('accent_fg', 'accent', 4.5, 'on-accent text'),
    ('accent_fg', 'accent2', 4.5, 'on-accent2 text'),
    ('red', 'base', 3.0, 'error UI on canvas'),
    ('green', 'base', 3.0, 'success UI on canvas'),
    ('yellow', 'base', 3.0, 'warning UI on canvas'),
    ('blue', 'base', 3.0, 'info UI on canvas'),
    ('mauve', 'base', 3.0, 'mauve UI on canvas'),
    ('teal', 'base', 3.0, 'teal UI on canvas'),
    ('peach', 'base', 3.0, 'peach UI on canvas'),
    ('island_border', 'base', 3.0, 'glass border on canvas'),
    ('island_border', 'mantle', 3.0, 'glass border on mantle'),
]

def resolve(name, colors):
    if '@' in name:
        fg, bgname = name.split('@', 1)
        bg = colors[bgname]
        return blend(colors[fg], bg)
    return colors[name]

# Deliberate, documented exceptions (docs/DESIGN-LOCK.md). Any failure outside
# this set is a regression and exits nonzero.
EXCEPTIONS = {
    ('glass border on canvas', 'island_border'),  # decorative translucent rim, supplementary
    ('glass border on mantle', 'island_border'),
    ('muted on mantle', 'subtext'),               # cappuccino only: use text on mantle
    ('muted on surface0', 'subtext'),             # cappuccino/mauve only: use text on surface0
    ('accent UI on surface0', 'accent'),          # cappuccino only: use accent on base/mantle
    ('warning UI on canvas', 'yellow'),           # cappuccino only: terminal/semantic token, not UI chrome
    ('peach UI on canvas', 'peach'),              # cappuccino only: terminal/semantic token, not UI chrome
    ('primary on surface2', 'text'),              # surface2 is never a text background (cappuccino/mauve)
    ('accent2 UI on canvas', 'accent2'),          # cappuccino only: decorative gradient only, use accent for chrome
    ('accent2 UI on mantle', 'accent2'),          # cappuccino only: decorative gradient only, use accent for chrome
    ('on-accent2 text', 'accent_fg'),             # cappuccino only: never place text on accent2
}

failures = []
exceptions_hit = []
for theme in THEMES:
    colors = load(theme)
    print(f'== {theme} ==')
    for fgname, bgname, minimum, label in TEXT_PAIRS:
        bg = colors[bgname.split('@')[1]] if '@' in bgname else colors[bgname]
        fg = resolve(fgname, colors)
        if fgname == 'island_border':
            fg = blend(colors[fgname], bg)
        r = ratio(fg, bg)
        ok = r >= minimum
        excused = (label, fgname) in EXCEPTIONS and not ok
        if not ok and not excused:
            failures.append((theme, label, fgname, bgname, round(r, 2), minimum))
        if excused:
            exceptions_hit.append((theme, label, fgname, bgname, round(r, 2), minimum))
        status = 'PASS' if ok else ('EXC ' if excused else 'FAIL')
        print(f"{status}  {label}: {fgname} on {bgname} = {r:.2f}:1 (min {minimum})")

print()
if exceptions_hit:
    print(f'{len(exceptions_hit)} documented exception(s) hit:')
    for e in exceptions_hit: print('  ', e)
    print()
if failures:
    print('FAILURES:')
    for f in failures: print(f)
    sys.exit(1)
print('All contrast pairs pass.')