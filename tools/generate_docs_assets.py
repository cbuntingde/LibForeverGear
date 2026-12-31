"""Generate original LibForeverGear documentation artwork.

All images are documentation-only originals drawn from vector primitives and
system fonts. No Blizzard textures, fonts or third-party art are bundled.
Outputs docs/images/banner.png, banner.svg, architecture.svg and scoring-flow.svg.
"""
from pathlib import Path
import math

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "images"
OUT.mkdir(parents=True, exist_ok=True)
S = 2

BG_TOP = (24, 27, 31)
BG_BOTTOM = (11, 12, 14)
EDGE = (94, 77, 54)
EDGE_SOFT = (120, 96, 58)
GOLD = (232, 186, 102)
TEXT = (240, 232, 217)
MUTED = (184, 184, 176)
STEEL = (122, 148, 166)
GREEN = (145, 217, 161)
PANEL = (27, 29, 33)
PANEL2 = (34, 37, 42)


def font(name, size):
    paths = {
        "bold": ["C:/Windows/Fonts/georgiab.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"],
        "serif": ["C:/Windows/Fonts/georgia.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"],
        "mono": ["C:/Windows/Fonts/consolab.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"],
        "mono_r": ["C:/Windows/Fonts/consola.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"],
    }
    for path in paths.get(name, paths["serif"]):
        try:
            return ImageFont.truetype(path, int(size * S))
        except OSError:
            continue
    return ImageFont.load_default()


def sc(value):
    return int(round(value * S))


def gradient(width, height, top, bottom):
    img = Image.new("RGB", (width, height))
    draw = ImageDraw.Draw(img)
    for y in range(height):
        t = y / max(1, height - 1)
        draw.line([(0, y), (width, y)], fill=tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return img.convert("RGBA")


def glow(img, cx, cy, rx, ry, color, blur):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([sc(cx - rx), sc(cy - ry), sc(cx + rx), sc(cy + ry)], fill=color)
    layer = layer.filter(ImageFilter.GaussianBlur(blur * S))
    img.alpha_composite(layer)


def rounded(draw, box, radius, fill=None, outline=None, width=1):
    draw.rounded_rectangle([sc(box[0]), sc(box[1]), sc(box[2]), sc(box[3])], radius=sc(radius), fill=fill,
                           outline=outline, width=max(1, sc(width)))


def line(draw, points, fill, width=1):
    draw.line([(sc(x), sc(y)) for x, y in points], fill=fill, width=max(1, sc(width)))


def text(draw, xy, value, fnt, fill, anchor="la"):
    draw.text((sc(xy[0]), sc(xy[1])), value, font=fnt, fill=fill, anchor=anchor)


def gear_emblem(draw, cx, cy, radius, teeth=12):
    inner = radius * 0.78
    outer = radius
    points = []
    for index in range(teeth * 4):
        angle = (index / (teeth * 4)) * math.tau - math.pi / 2
        step = index % 4
        r = outer if step in (1, 2) else inner
        points.append((sc(cx + math.cos(angle) * r), sc(cy + math.sin(angle) * r)))
    draw.polygon(points, fill=(20, 23, 27), outline=EDGE)
    draw.line(points + [points[0]], fill=GOLD, width=sc(3))
    ring = radius * 0.60
    draw.ellipse([sc(cx - ring), sc(cy - ring), sc(cx + ring), sc(cy + ring)], fill=(27, 30, 35), outline=EDGE_SOFT,
                 width=sc(2))
    shield = [(cx, cy - radius * 0.40), (cx + radius * 0.30, cy - radius * 0.26),
              (cx + radius * 0.27, cy + radius * 0.10), (cx, cy + radius * 0.42),
              (cx - radius * 0.27, cy + radius * 0.10), (cx - radius * 0.30, cy - radius * 0.26)]
    draw.polygon([(sc(x), sc(y)) for x, y in shield], fill=(52, 41, 25), outline=GOLD)
    draw.line([(sc(x), sc(y)) for x, y in shield + [shield[0]]], fill=GOLD, width=sc(3))
    draw.line([(sc(cx), sc(cy - radius * 0.22)), (sc(cx), sc(cy + radius * 0.22))], fill=TEXT, width=sc(3))
    draw.line([(sc(cx - radius * 0.13), sc(cy - radius * 0.02)), (sc(cx + radius * 0.13), sc(cy - radius * 0.02))],
              fill=TEXT, width=sc(3))


def save(img, name):
    img = img.resize((img.width // S, img.height // S), Image.LANCZOS)
    path = OUT / name
    img.save(path, "PNG", optimize=True)
    print(path)


def banner_png():
    width, height = 1280, 360
    img = gradient(width * S, height * S, BG_TOP, BG_BOTTOM)
    glow(img, 190, 180, 200, 160, (232, 186, 102, 34), 58)
    draw = ImageDraw.Draw(img)
    rounded(draw, (18, 18, width - 18, height - 18), 18, outline=EDGE, width=3)
    rounded(draw, (27, 27, width - 27, height - 27), 13, outline=EDGE_SOFT, width=1)
    gear_emblem(draw, 178, 180, 104)
    text(draw, (336, 84), "LibForeverGear", font("bold", 80), TEXT)
    line(draw, [(340, 196), (1124, 196)], EDGE, 1)
    text(draw, (340, 214), "Gear, consumable and race data with shared scoring helpers", font("serif", 25), MUTED)
    text(draw, (340, 252), "World of Warcraft: Forever 1.60.1  ·  Interface 16001  ·  Lua 5.1", font("mono", 15), GOLD)
    chips = ["9 classes", "28 specs", "119 consumables"]
    x = 340
    for label in chips:
        fnt = font("mono_r", 13)
        w = draw.textlength(label, font=fnt) / S + 26
        rounded(draw, (x, 288, x + w, 316), 14, fill=PANEL, outline=EDGE, width=1)
        text(draw, (x + 13, 302), label, fnt, MUTED, "lm")
        x += w + 10
    rounded(draw, (x, 288, x + 262, 316), 14, fill=(46, 36, 22), outline=GOLD, width=1)
    text(draw, (x + 13, 302), "Version 0.2.2  ·  MIT  ·  advisory", font("mono", 13), (255, 233, 190), "lm")
    save(img, "banner.png")


def banner_svg():
    chips = [("9 classes", 340), ("28 specs", 454), ("119 consumables", 568)]
    chip_svg = []
    for label, x in chips:
        width = 100 if label != "119 consumables" else 140
        chip_svg.append(
            f'<rect x="{x}" y="288" width="{width}" height="28" rx="14" fill="#1b1d21" stroke="#5e4d36"/>'
            f'<text x="{x + 13}" y="307" font-family="Consolas, monospace" font-size="13" fill="#b8b8b0">{label}</text>'
        )
    gear_teeth = []
    cx, cy, radius, inner, teeth = 178, 180, 104, 81, 12
    pts = []
    for index in range(teeth * 4):
        angle = (index / (teeth * 4)) * math.tau - math.pi / 2
        r = radius if index % 4 in (1, 2) else inner
        pts.append(f"{cx + math.cos(angle) * r:.1f},{cy + math.sin(angle) * r:.1f}")
    gear_teeth.append(f'<polygon points="{" ".join(pts)}" fill="#14171b" stroke="#e8ba66" stroke-width="3"/>')
    gear_teeth.append('<circle cx="178" cy="180" r="62" fill="#1b1e23" stroke="#78603a" stroke-width="2"/>')
    gear_teeth.append('<polygon points="178,138 209,153 206,190 178,224 150,190 147,153" '
                      'fill="#34291a" stroke="#e8ba66" stroke-width="3"/>')
    gear_teeth.append('<path d="M178 157 V203 M164 178 H192" stroke="#f0e8d9" stroke-width="3"/>')
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="360" viewBox="0 0 1280 360" role="img" aria-label="LibForeverGear banner">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#181b1f"/><stop offset="1" stop-color="#0b0c0e"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.15" cy="0.5" r="0.45">
      <stop offset="0" stop-color="#e8ba66" stop-opacity="0.16"/><stop offset="1" stop-color="#e8ba66" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="1280" height="360" fill="url(#bg)"/>
  <rect width="1280" height="360" fill="url(#glow)"/>
  <rect x="18" y="18" width="1244" height="324" rx="18" fill="none" stroke="#5e4d36" stroke-width="3"/>
  <rect x="27" y="27" width="1226" height="306" rx="13" fill="none" stroke="#78603a" stroke-width="1"/>
  {"".join(gear_teeth)}
  <text x="336" y="152" font-family="Georgia, 'DejaVu Serif', serif" font-weight="700" font-size="80" fill="#f0e8d9">LibForeverGear</text>
  <line x1="340" y1="196" x2="1124" y2="196" stroke="#5e4d36"/>
  <text x="340" y="240" font-family="Georgia, 'DejaVu Serif', serif" font-size="25" fill="#b8b8b0">Gear, consumable and race data with shared scoring helpers</text>
  <text x="340" y="268" font-family="Consolas, monospace" font-weight="700" font-size="15" fill="#e8ba66">World of Warcraft: Forever 1.60.1  ·  Interface 16001  ·  Lua 5.1</text>
  {"".join(chip_svg)}
  <rect x="718" y="288" width="262" height="28" rx="14" fill="#2e2416" stroke="#e8ba66"/>
  <text x="731" y="307" font-family="Consolas, monospace" font-weight="700" font-size="13" fill="#ffe9be">Version 0.2.2  ·  MIT  ·  advisory</text>
</svg>
'''
    (OUT / "banner.svg").write_text(svg, encoding="utf-8")
    print(OUT / "banner.svg")


def architecture_svg():
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="720" viewBox="0 0 1120 720" role="img" aria-label="LibForeverGear architecture diagram">
  <defs>
    <marker id="arrow" markerWidth="10" markerHeight="10" refX="8" refY="3" orient="auto">
      <path d="M0,0 L8,3 L0,6 Z" fill="#b8b8b0"/>
    </marker>
    <style>
      .box { fill: #1b1d21; stroke: #5e4d36; stroke-width: 1.5; }
      .inner { fill: #22252a; stroke: #3d4550; stroke-width: 1; }
      .title { font-family: Georgia, 'DejaVu Serif', serif; font-weight: 700; fill: #f0e8d9; }
      .body { font-family: Georgia, 'DejaVu Serif', serif; fill: #b8b8b0; }
      .mono { font-family: Consolas, 'DejaVu Sans Mono', monospace; fill: #e8ba66; }
      .flow { stroke: #b8b8b0; stroke-width: 1.5; fill: none; marker-end: url(#arrow); }
      .dash { stroke: #78603a; stroke-width: 1.2; stroke-dasharray: 5 4; fill: none; }
    </style>
  </defs>
  <rect width="1120" height="720" fill="#111214"/>
  <text x="560" y="40" text-anchor="middle" class="title" font-size="24">LibForeverGear architecture</text>
  <text x="560" y="64" text-anchor="middle" class="body" font-size="14">Shared data and advisory scoring for WoW Forever addons (documentation illustration)</text>

  <rect x="40" y="90" width="310" height="120" rx="8" class="box"/>
  <text x="60" y="118" class="title" font-size="17">AutoGear</text>
  <text x="60" y="140" class="body" font-size="13">Required dependency</text>
  <text x="60" y="160" class="body" font-size="13">Live bag and quest comparisons,</text>
  <text x="60" y="178" class="body" font-size="13">eligibility and armor policy</text>

  <rect x="770" y="90" width="310" height="120" rx="8" class="box"/>
  <text x="790" y="118" class="title" font-size="17">ForeverAuction</text>
  <text x="790" y="140" class="body" font-size="13">Optional dependency</text>
  <text x="790" y="160" class="body" font-size="13">Catalog rescoring, race modifiers</text>
  <text x="790" y="178" class="body" font-size="13">and consumable lookups</text>

  <rect x="250" y="260" width="620" height="220" rx="10" class="box"/>
  <text x="560" y="290" text-anchor="middle" class="title" font-size="19">LibForeverGear 0.2.2 (Interface 16001, Lua 5.1)</text>

  <rect x="274" y="306" width="180" height="150" rx="6" class="inner"/>
  <text x="288" y="330" class="mono" font-size="14">Core.lua</text>
  <text x="288" y="352" class="body" font-size="12">Registration and</text>
  <text x="288" y="369" class="body" font-size="12">queries, brackets,</text>
  <text x="288" y="386" class="body" font-size="12">stat normalization,</text>
  <text x="288" y="403" class="body" font-size="12">ScoreStats/</text>
  <text x="288" y="420" class="body" font-size="12">ScoreRecord, providers</text>

  <rect x="470" y="306" width="180" height="150" rx="6" class="inner"/>
  <text x="484" y="330" class="mono" font-size="14">Live.lua</text>
  <text x="484" y="352" class="body" font-size="12">GetProfile,</text>
  <text x="484" y="369" class="body" font-size="12">ReadLiveStats,</text>
  <text x="484" y="386" class="body" font-size="12">ScoreLiveStats,</text>
  <text x="484" y="403" class="body" font-size="12">ScoreLiveItem,</text>
  <text x="484" y="420" class="body" font-size="12">ParseTooltipDps</text>

  <rect x="666" y="306" width="180" height="150" rx="6" class="inner"/>
  <text x="680" y="330" class="mono" font-size="14">Evidence.lua</text>
  <text x="680" y="352" class="body" font-size="12">Explicit capture of</text>
  <text x="680" y="369" class="body" font-size="12">cached item and</text>
  <text x="680" y="386" class="body" font-size="12">combat-rating</text>
  <text x="680" y="403" class="body" font-size="12">observations;</text>
  <text x="680" y="420" class="body" font-size="12">read-only</text>

  <rect x="40" y="540" width="470" height="130" rx="8" class="box"/>
  <text x="60" y="568" class="title" font-size="16">Embedded data (generated)</text>
  <text x="60" y="590" class="body" font-size="13">9 class files: 28 specs × 7 brackets, 29,382 ranked rows</text>
  <text x="60" y="610" class="body" font-size="13">Weights.lua · Consumables.lua (119) · Races.lua (10)</text>
  <text x="60" y="630" class="mono" font-size="12">Source: world_2026-11-13.sql (build 70938), generated 2026-12-30</text>
  <text x="60" y="650" class="body" font-size="12">Status: stale, heuristic, advisory only</text>

  <rect x="610" y="540" width="470" height="130" rx="8" class="box"/>
  <text x="630" y="568" class="title" font-size="16">WoW Forever client (target build 1.60.1.71619)</text>
  <text x="630" y="590" class="body" font-size="13">C_Item.GetItemInfo / GetItemInfoInstant / GetItemStats</text>
  <text x="630" y="610" class="body" font-size="13">C_Item.GetItemSpell / GetItemUniquenessByID / C_TooltipInfo</text>
  <text x="630" y="630" class="body" font-size="13">Combat rating APIs; pcall and issecretvalue guards</text>
  <text x="630" y="650" class="mono" font-size="12">Read-only: no frames, events, requests or protected actions</text>

  <path d="M195 210 V235 H330 V258" class="flow"/>
  <path d="M925 210 V235 H790 V258" class="flow"/>
  <path d="M275 540 V505 H560 V482" class="flow"/>
  <path d="M845 540 V505 H560 V482" class="flow"/>
  <text x="556" y="520" text-anchor="middle" class="body" font-size="12">exact links and cached observations are read via guarded API calls</text>
</svg>
'''
    (OUT / "architecture.svg").write_text(svg, encoding="utf-8")
    print(OUT / "architecture.svg")


def scoring_flow_svg():
    steps = [
        ("Exact item link", ["|Hitem:...|h from bag,", "quest or equipment"], 40),
        ("C_Item APIs", ["GetItemStats,", "GetItemInfoInstant,", "GetItemInfo, GetItemSpell"], 240),
        ("ReadLiveStats", ["Normalize aliases,", "reject conflicting", "or invalid stats"], 440),
        ("ScoreLiveStats", ["Channel-aware split", "ratings, cap budgets,", "slot-aware DPS"], 640),
        ("ScoreLiveItem", ["Abstain on trinkets,", "enchants, sets, effects;", "guard secret values"], 840),
    ]
    boxes = []
    for title, lines, x in steps:
        boxes.append(f'<rect x="{x}" y="110" width="170" height="150" rx="8" class="box"/>')
        boxes.append(f'<text x="{x + 14}" y="138" class="title" font-size="15">{title}</text>')
        for index, line in enumerate(lines):
            boxes.append(f'<text x="{x + 14}" y="{160 + index * 19}" class="body" font-size="12">{line}</text>')
    for x in (210, 410, 610, 810):
        boxes.append(f'<path d="M{x} 185 H{x + 28}" class="flow"/>')
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1060" height="440" viewBox="0 0 1060 440" role="img" aria-label="LibForeverGear live scoring flow">
  <defs>
    <marker id="arrow" markerWidth="10" markerHeight="10" refX="8" refY="3" orient="auto">
      <path d="M0,0 L8,3 L0,6 Z" fill="#b8b8b0"/>
    </marker>
    <style>
      .box {{ fill: #1b1d21; stroke: #5e4d36; stroke-width: 1.5; }}
      .title {{ font-family: Georgia, 'DejaVu Serif', serif; font-weight: 700; fill: #f0e8d9; }}
      .body {{ font-family: Georgia, 'DejaVu Serif', serif; fill: #b8b8b0; }}
      .mono {{ font-family: Consolas, 'DejaVu Sans Mono', monospace; fill: #e8ba66; }}
      .flow {{ stroke: #b8b8b0; stroke-width: 1.5; fill: none; marker-end: url(#arrow); }}
      .abstain {{ fill: #2a1f1d; stroke: #96503e; stroke-width: 1.2; }}
    </style>
  </defs>
  <rect width="1060" height="440" fill="#111214"/>
  <text x="530" y="40" text-anchor="middle" class="title" font-size="22">Advisory live scoring flow</text>
  <text x="530" y="64" text-anchor="middle" class="body" font-size="13">ScoreLiveItem returns a number and "LibForeverGear (advisory)", or nil plus a reason</text>
  {"".join(boxes)}
  <path d="M985 185 H1030" class="dash"/>
  <rect x="40" y="320" width="470" height="90" rx="8" class="abstain"/>
  <text x="60" y="348" class="title" font-size="15">Abstain: nil + reason</text>
  <text x="60" y="370" class="body" font-size="13">Effect value unmodeled · Set bonus value unmodeled</text>
  <text x="60" y="390" class="body" font-size="13">Enchanted item value unmodeled · Weapon DPS unavailable</text>
  <rect x="550" y="320" width="470" height="90" rx="8" class="box"/>
  <text x="570" y="348" class="mono" font-size="13">Output</text>
  <text x="570" y="370" class="body" font-size="13">Scores use heuristic profile weights (primary stat = 1.0).</text>
  <text x="570" y="390" class="body" font-size="13">Consumers still own eligibility, replacement-set and automation rules.</text>
  <text x="530" y="430" text-anchor="middle" class="body" font-size="12">Illustration of current library behavior; not a diagram of in-game UI.</text>
</svg>
'''
    (OUT / "scoring-flow.svg").write_text(svg, encoding="utf-8")
    print(OUT / "scoring-flow.svg")


if __name__ == "__main__":
    banner_png()
    banner_svg()
    architecture_svg()
    scoring_flow_svg()
