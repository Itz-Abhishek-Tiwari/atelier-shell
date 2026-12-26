"""wallpaper-dark / wallpaper-light: palettes built from the wallpaper's main colour (OKLCH).
"""
import json
import sys
from pathlib import Path
from .colour import oklch_hex, oklch_of
from .core import HOME, USER_THEMES, state, write
from .engine import apply


# "wallpaper-dark" / "wallpaper-light": palettes built around the wallpaper's main colour (OKLCH,
# Material-You-like). Written to ~/.config/atelier/themes and regenerated when the wallpaper changes.
WALL_FILE = HOME / ".cache/current_wallpaper"
WALL_IDS = ("wallpaper-dark", "wallpaper-light")
# semantic roles keep their meaning (red = error …); hues in OKLCH degrees
ROLE_HUES = {"red": 20, "peach": 50, "yellow": 95, "green": 145, "teal": 180, "sky": 215,
             "sapphire": 235, "blue": 260, "lavender": 280, "mauve": 305, "pink": 345}


def wallpaper_analyse(path):
    """The wallpaper's real colours: tint of its darks and lights, plus up to two accent colours."""
    import math
    from PIL import Image
    im = Image.open(path)
    im.seek(0)
    im = im.convert("RGB")
    im.thumbnail((160, 160))
    q = im.quantize(colors=32, method=Image.Quantize.MEDIANCUT)
    pal = q.getpalette()
    counts = q.getcolors(256) or []
    total = sum(n for n, _ in counts) or 1
    cl = []
    for n, i in counts:
        L, C, H = oklch_of(*pal[i * 3:i * 3 + 3])
        cl.append((L, C, H, n / total))

    def tint(sel):                                     # share-weighted mean in a/b → (C, H)
        w = sum(x[3] for x in sel)
        if not w:
            return 0.0, 0.0
        A = sum(x[1] * math.cos(math.radians(x[2])) * x[3] for x in sel) / w
        B = sum(x[1] * math.sin(math.radians(x[2])) * x[3] for x in sel) / w
        return math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360

    dark = tint([x for x in cl if x[0] < 0.5]) if any(x[0] < 0.5 for x in cl) else tint(cl)
    light = tint([x for x in cl if x[0] > 0.65]) if any(x[0] > 0.65 for x in cl) else tint(cl)
    # accent candidates: real colours (not greys), scored by how much of the image they cover × chroma
    cand = sorted((x for x in cl if x[1] >= 0.045 and 0.25 <= x[0] <= 0.93),
                  key=lambda x: -(x[3] ** 0.5) * min(x[1], 0.2))
    seeds = []
    for x in cand:
        if all(abs((x[2] - y[2] + 540) % 360 - 180) > 35 for y in seeds):
            seeds.append(x)
        if len(seeds) == 2:
            break
    return {"dark": dark, "light": light, "seeds": seeds}


def wallpaper_theme(w, dark):
    seeds = w["seeds"]
    mono = not seeds                                   # black-and-white / grey wallpaper
    nC, nH = w["dark"] if dark else w["light"]
    nC = min(nC, 0.035)
    H = seeds[0][2] if seeds else nH
    vivid = min(1.0, max(0.35, (seeds[0][1] / 0.12) if seeds else 0.35))   # wallpaper colourfulness

    def harm(h):                                       # pull role hues toward the wallpaper's hue
        d = (H - h + 540) % 360 - 180
        return (h + max(-15, min(15, d * 0.25))) % 360

    if dark:
        neutrals = {"crust": .14, "mantle": .17, "base": .205, "surface0": .26, "surface1": .31, "surface2": .36,
                    "overlay0": .50, "overlay1": .58, "subtext0": .75, "subtext1": .82, "text": .92}
        roleL, accL = .80, (.70, .86)
    else:
        neutrals = {"crust": .88, "mantle": .925, "base": .965, "surface0": .895, "surface1": .855, "surface2": .80,
                    "overlay0": .62, "overlay1": .55, "subtext0": .45, "subtext1": .38, "text": .26}
        roleL, accL = .56, (.42, .58)
    roleC = (.11 if dark else .14) * vivid
    colors = {k: oklch_hex(L, nC, nH) for k, L in neutrals.items()}
    for role, h in ROLE_HUES.items():
        colors[role] = oklch_hex(roleL + (.07 if role == "yellow" else 0), roleC, harm(h))

    def nearest(h, taken=()):
        return min((r for r in ROLE_HUES if r not in taken),
                   key=lambda r: abs((ROLE_HUES[r] - h + 540) % 360 - 180))

    if mono:
        # the wallpaper has no colour: accent is its own light (dark theme) / dark (light theme) tone
        accent = "lavender"                            # a decorative slot: keep red/yellow/green meaningful
        colors[accent] = oklch_hex(.88 if dark else .30, nC, nH)
    else:
        taken = []
        for sL, sC, sH, _ in seeds:                    # put the real wallpaper colours in the palette
            r = nearest(sH, taken)
            taken.append(r)
            colors[r] = oklch_hex(max(accL[0], min(accL[1], sL)), min(sC, 0.18), sH)
        accent = taken[0]
    c = colors
    if dark:
        ansi = [c["surface1"], c["red"], c["green"], c["yellow"], c["blue"], c["pink"], c["teal"], c["subtext1"],
                c["surface2"], c["red"], c["green"], c["yellow"], c["blue"], c["pink"], c["teal"], c["subtext0"]]
    else:
        ansi = [c["subtext1"], c["red"], c["green"], c["yellow"], c["blue"], c["pink"], c["teal"], c["surface2"],
                c["subtext0"], c["red"], c["green"], c["yellow"], c["blue"], c["pink"], c["teal"], c["surface1"]]
    v = "dark" if dark else "light"
    return {
        "id": f"wallpaper-{v}", "name": f"Wallpaper {v.title()}", "variant": v, "accent": accent,
        "pair": "wallpaper-light" if dark else "wallpaper-dark",
        "description": "Monochrome, from your wallpaper" if mono else "Colours from your wallpaper",
        "colors": colors, "ansi": ansi,
        "vscode": {"theme": "Dark Modern" if dark else "Light Modern"},
        "bat": "base16",
    }


def cmd_wallpaper(path=None, force=False):
    """Regenerate the wallpaper themes; re-apply if one of them is active."""
    path = path or (WALL_FILE.read_text().strip() if WALL_FILE.exists() else "")
    if not path or not Path(path).is_file():
        sys.exit(f"no wallpaper image: {path!r}")
    p = Path(path)
    stamp = f"{p.resolve()}:{p.stat().st_mtime_ns}"
    prev = USER_THEMES / "wallpaper-dark.json"
    try:
        same = json.loads(prev.read_text()).get("source") == stamp
    except Exception:
        same = False
    cur = state().get("current", "")
    if not (same and not force):
        w = wallpaper_analyse(path)
        for dark in (True, False):
            t = wallpaper_theme(w, dark)
            t["source"] = stamp
            write(USER_THEMES / f"{t['id']}.json", json.dumps(t, indent=2))
    if cur in WALL_IDS and not (same and not force):
        apply(cur)
    else:
        print(json.dumps({"status": "ok", "generated": not same, "applied": False}))
