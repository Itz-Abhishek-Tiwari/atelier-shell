#!/usr/bin/env python3
"""Build the Atelier rEFInd theme: every boot entry is a print with a name strip.

rEFInd can only draw square icons in one centred row and a fixed-width font, so each "icon"
here is a whole card with its name already set in Inter, and rEFInd's own labels are hidden.
The accent and greys come from the live desktop theme (~/.config/atelier/theme.json).

prints.webp holds four crops from Hokusai's Thirty-six Views of Mount Fuji (ca. 1830-32), public
domain scans from The Met's Open Access collection (metmuseum.org/art/collection/search/<id>):
  45434 Under the Wave off Kanagawa    55736 South Wind, Clear Sky (Red Fuji)
  56216 Noboto Bay                     57006 Storm below Mount Fuji
Writes into OUT_DIR:

  theme.conf             included from refind.conf
  background.png         the four prints, blurred together and dimmed
  selection_big.png      the accent outline behind the selected card
  selection_small.png    the same for the small tool icons
  font.png               for rEFInd's own messages (it only takes a monospaced PNG strip)
  icons/os_*.png         the cards, plus plain glyphs for USB sticks and unknown systems
  icons/func_*.png       tool icons (shutdown, reboot, firmware)

    build-theme.py OUT_DIR [--width 1920 --height 1080] [--preview preview.png]

system/boot/refind/install.sh calls this and copies the result to <ESP>/EFI/refind/themes/atelier.
"""
import argparse
import json
import math
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
HOME = Path.home()
INTER = "/usr/share/fonts/inter/Inter.ttc"
INTER_DISPLAY_SEMIBOLD, INTER_REGULAR = 30, 0
MONO = HOME / ".local/share/fonts/SpaceMono/SpaceMonoNerdFontMono-Regular.ttf"
MONO_FALLBACK = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-Medium.ttf"
GLYPHS = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontPropo-Regular.ttf"

STRIP_BG = (24, 22, 22)
INK = (13, 12, 12)                   # the cards are always dark, also with a light desktop theme
# sizes on a 1080-line screen. rEFInd's tile is 9/8 of a big icon and 4/3 of a small one; with
# 320 px icons five tiles fit on a 1920 px screen, and it shows one fewer than fit: four.
ICON, CARD_W, SMALL = 320, 264, 96
STRIP = 64                           # the name strip under the print

# icon name: (panel, title, caption)
CARDS = {
    "arch_zen": (0, "Arch Linux", "zen kernel"),
    "arch": (2, "Arch Linux", "standard kernel"),
    "arch_other": (2, "Arch Linux", "other kernel"),
    "grub": (1, "GRUB", "fallback menu"),
    "fortnite": (3, "Fortnite", "restarts once"),
}
GLYPH_OS = {"linux": 0xF033D, "unknown": 0xF02CA, "windows": 0xF05B3}
# rEFInd's own file names ("reset" is the restart tool): a missing one falls back to its stock icon
FUNC = {"shutdown": "Shut down", "reset": "Restart", "firmware": "Firmware"}


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def palette():
    try:
        t = json.loads((HOME / ".config/atelier/theme.json").read_text())
        c = {k: v for k, v in t["colors"].items() if isinstance(v, str)}
    except (OSError, ValueError, KeyError):
        t, c = {}, {}
    if t.get("variant") == "light":          # its greys are too dark for this dark screen
        c = {"accent": c.get("accent", "#8ba4b0")}
    c = {"text": "#c5c9c5", "subtext0": "#9e9b93", "accent": "#8ba4b0", **c}
    return {k: hex_rgb(c[k]) for k in ("text", "subtext0", "accent")}


def art():
    """The four prints, a little dimmed: their paper is bright on a dark screen."""
    sheet = Image.open(HERE / "prints.webp").convert("RGB")
    w = sheet.width // 4
    return [ImageEnhance.Brightness(sheet.crop((i * w, 0, (i + 1) * w, sheet.height))).enhance(0.9) for i in range(4)]


def card(panel, title, caption, size, c, k=2):
    n, w = size * k, round(size * CARD_W / ICON) * k
    u = n / ICON                             # one design pixel
    p = Image.new("RGB", (w, n), STRIP_BG)
    p.paste(panel.resize((w, n - round(STRIP * u)), Image.LANCZOS), (0, 0))
    d = ImageDraw.Draw(p)
    d.text((16 * u, n - 41 * u), title, anchor="lm", fill=(232, 234, 232),
           font=ImageFont.truetype(INTER, round(19 * u), index=INTER_DISPLAY_SEMIBOLD))
    d.text((16 * u, n - 19 * u), caption, anchor="lm", fill=c["subtext0"],
           font=ImageFont.truetype(INTER, round(13 * u), index=INTER_REGULAR))
    mask = Image.new("L", p.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, n - 1), 5 * u, fill=255)
    im = Image.new("RGBA", (n, n), INK + (0,))
    im.paste(p, ((n - w) // 2, 0), mask)
    return im.resize((size, size), Image.LANCZOS)


def glyph(size, cp, px, colour, k=4):
    f = ImageFont.truetype(GLYPHS, px * k)
    l, t, r, b = f.getbbox(chr(cp))
    im = Image.new("RGBA", (size * k, size * k), colour + (0,))
    ImageDraw.Draw(im).text(((size * k - (r - l)) / 2 - l, (size * k - (b - t)) / 2 - t), chr(cp),
                            font=f, fill=colour + (255,))
    return im.resize((size, size), Image.LANCZOS)


def tool(name, caption, size, c, k=4):
    """A labelled button: a line icon on a quiet square, its name underneath."""
    n = size * k
    u = n / SMALL
    im = Image.new("RGBA", (n, n), c["text"] + (0,))
    d = ImageDraw.Draw(im)
    b, top = 48 * u, 12 * u                  # the square
    x0 = (n - b) / 2
    d.rounded_rectangle((x0, top, x0 + b, top + b), 8 * u, fill=c["text"] + (22,), outline=c["text"] + (46,), width=round(u))
    g = 22 * u / 24                          # the icon, on a 24-unit grid with round 2-unit strokes
    ox, oy, w = n / 2 - 12 * g, top + b / 2 - 12 * g, 2 * g
    ink = (232, 234, 232, 255)

    def dot(x, y):
        d.ellipse((ox + x * g - w / 2, oy + y * g - w / 2, ox + x * g + w / 2, oy + y * g + w / 2), fill=ink)

    def line(*pts):
        d.line([(ox + x * g, oy + y * g) for x, y in pts], fill=ink, width=round(w))
        for x, y in pts:
            dot(x, y)

    def arc(cx, cy, rad, a0, a1):
        e = rad * g + w / 2
        d.arc((ox + cx * g - e, oy + cy * g - e, ox + cx * g + e, oy + cy * g + e), a0, a1, fill=ink, width=round(w))
        for a in (a0, a1):
            dot(cx + rad * math.cos(math.radians(a)), cy + rad * math.sin(math.radians(a)))

    if name == "shutdown":
        line((12, 2.5), (12, 12))
        arc(12, 13, 8.8, -45, 225)
    elif name == "reset":
        arc(12, 12, 9, 0, 316)
        line((18.5, 5.8), (21, 8.2))
        line((21, 3), (21, 8.2), (15.8, 8.2))
    else:                                    # a chip
        for half, rad in ((7.5, 2), (2.6, 0.6)):
            d.rounded_rectangle((ox + (12 - half) * g - w / 2, oy + (12 - half) * g - w / 2,
                                 ox + (12 + half) * g + w / 2, oy + (12 + half) * g + w / 2),
                                rad * g, outline=ink, width=round(w))
        for t in (9, 15):
            for a, z in ((1.8, 3.4), (20.6, 22.2)):
                line((t, a), (t, z))
                line((a, t), (z, t))
    d.text((n / 2, 76 * u), caption, anchor="mm", fill=c["subtext0"] + (255,),
           font=ImageFont.truetype(INTER, round(13 * u), index=INTER_REGULAR))
    return im.resize((size, size), Image.LANCZOS)


def icons(out, c, big, small, panels):
    d = out / "icons"
    d.mkdir(exist_ok=True)
    for name, (i, title, caption) in CARDS.items():
        card(panels[i], title, caption, big, c).save(d / f"os_{name}.png", optimize=True)
    for name, cp in GLYPH_OS.items():
        glyph(big, cp, round(big * 0.28), c["text"]).save(d / f"os_{name}.png")
    # rEFInd stamps this badge on firmware_bootnum entries (Fortnite) even with "hideui badges"
    Image.new("RGBA", (big // 4, big // 4), (0, 0, 0, 0)).save(d / "vol_efi.png")
    for name, caption in FUNC.items():
        tool(name, caption, small, c).save(d / f"func_{name}.png")


def selections(out, c, big, small, k=4):
    tile = big * 9 // 8
    u = big / ICON * k
    S = Image.new("RGBA", (tile * k, tile * k), c["accent"] + (0,))
    x, y = (tile * k - CARD_W * u) / 2 - 6 * u, (tile * k - ICON * u) / 2 - 6 * u
    box = (x, y, tile * k - x, tile * k - y)
    glow = Image.new("L", S.size, 0)
    ImageDraw.Draw(glow).rounded_rectangle(box, 11 * u, fill=120)
    S.putalpha(glow.filter(ImageFilter.GaussianBlur(5 * u)))
    ImageDraw.Draw(S).rounded_rectangle(box, 10 * u, fill=INK + (255,), outline=c["accent"] + (255,), width=round(2 * u))
    S.resize((tile, tile), Image.LANCZOS).save(out / "selection_big.png")

    # a ring around the button's square only, so it must line up with tool()
    tile = small * 4 // 3
    u = small / SMALL * k
    S = Image.new("RGBA", (tile * k, tile * k), c["accent"] + (0,))
    x, y = tile * k / 2, (tile - small) / 2 * k + 36 * u
    e = 28 * u
    ImageDraw.Draw(S).rounded_rectangle((x - e, y - e, x + e, y + e), 11 * u, fill=c["accent"] + (46,),
                                        outline=c["accent"] + (255,), width=round(2 * u))
    S.resize((tile, tile), Image.LANCZOS).save(out / "selection_small.png")


def background(out, W, H, panels):
    bg = Image.new("RGB", (W, H))
    for i, p in enumerate(panels):
        bg.paste(p.resize((W // 4 + 1, H)), (i * W // 4, 0))
    bg = Image.blend(bg.filter(ImageFilter.GaussianBlur(H * 0.14)), Image.new("RGB", (W, H), (11, 11, 11)), 0.84)
    # a trace of grain, or the dark gradient shows bands
    bg = ImageChops.add(bg, Image.effect_noise((W, H), 1.6).convert("RGB"), 1, -128)
    bg.save(out / "background.png", optimize=True)
    return bg


def font(out, c, H):
    """rEFInd's font: ASCII 32..126 plus one 'unknown' cell, in one row of equal cells."""
    f = ImageFont.truetype(str(MONO if MONO.is_file() else MONO_FALLBACK), round(19 * H / 1080))
    asc, desc = f.getmetrics()
    cw, ch = round(f.getlength("M")), asc + desc + 2
    chars = [chr(i) for i in range(32, 127)] + ["?"]
    im = Image.new("RGBA", (cw * len(chars), ch), c["text"] + (0,))
    d = ImageDraw.Draw(im)
    for i, s in enumerate(chars):
        d.text((i * cw, 1), s, font=f, fill=c["text"] + (255,))
    im.save(out / "font.png")


def theme_conf(out, W, H, big, small):
    (out / "theme.conf").write_text(f"""# Atelier rEFInd theme — generated by system/boot/refind/build-theme.py for {W}x{H}.
# Re-run system/boot/refind/install.sh after changing the desktop theme.
banner themes/atelier/background.png
banner_scale fillscreen
icons_dir themes/atelier/icons
selection_big themes/atelier/selection_big.png
selection_small themes/atelier/selection_small.png
font themes/atelier/font.png
big_icon_size {big}
small_icon_size {small}
# the cards carry their own names
hideui label,hints,badges
""")


def preview(path, bg, out, big, small, tool_selected=None):
    """What rEFInd draws, with the positions from its menu.c (gaps of 8 and 16 px)."""
    im = bg.convert("RGBA")
    W, H = im.size
    tb, ts = big * 9 // 8, small * 4 // 3
    y = H // 2 - tb // 2
    cards = ["arch_zen", "fortnite", "arch", "grub"]
    x = (W + 8 - (tb + 8) * len(cards)) // 2
    im.alpha_composite(Image.open(out / "selection_big.png"), (x, y))
    for i, n in enumerate(cards):
        im.alpha_composite(Image.open(out / f"icons/os_{n}.png"), (x + i * (tb + 8) + (tb - big) // 2, y + (tb - big) // 2))
    x = (W + 8 - (ts + 8) * 3) // 2
    for i, n in enumerate(("shutdown", "reset", "firmware")):
        if i == tool_selected:
            im.alpha_composite(Image.open(out / "selection_small.png"), (x + i * (ts + 8), y + tb + 16))
        im.alpha_composite(Image.open(out / f"icons/func_{n}.png"),
                           (x + i * (ts + 8) + (ts - small) // 2, y + tb + 16 + (ts - small) // 2))
    im.convert("RGB").save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--width", type=int, default=1920)
    ap.add_argument("--height", type=int, default=1080)
    ap.add_argument("--preview")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    for f in out.iterdir():
        shutil.rmtree(f) if f.is_dir() else f.unlink()
    s = min(a.width / 1920, a.height / 1080)
    big, small = round(ICON * s / 8) * 8, round(SMALL * s / 3) * 3
    c, panels = palette(), art()
    bg = background(out, a.width, a.height, panels)
    icons(out, c, big, small, panels)
    selections(out, c, big, small)
    font(out, c, a.height)
    theme_conf(out, a.width, a.height, big, small)
    if a.preview:
        preview(a.preview, bg, out, big, small)
    print(f"built rEFInd theme in {out} ({a.width}x{a.height})")


if __name__ == "__main__":
    sys.exit(main())
