#!/usr/bin/env python3
"""Build an Atelier boot animation (a Plymouth theme) in the current desktop colours.

    build.py summit  OUT_DIR                   a mountain at night: stars, drifting mist, first light
    build.py path/to/clip.mp4 OUT_DIR [--once] your own video or GIF (the first 6 seconds)

install.sh calls this as your user, then copies OUT_DIR into place. Images are drawn for a
1920x1080 screen; the script scales them on anything else.
"""
import argparse
import json
import math
import random
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageMath

HERE = Path(__file__).resolve().parent
SERIF = "/usr/share/fonts/noto/NotoSerifDisplay-Regular.ttf"
NAME = "atelier"                     # the installed theme's name, whichever style is inside
CLIP_FPS, CLIP_SECONDS, CLIP_BUDGET = 25, 6, 24 * 1024 * 1024


def palette():
    c = {"text": "#cdd6f4", "accent": "#cba6f7", "peach": "#fab387"}
    try:
        c.update(json.loads((Path.home() / ".config/atelier/theme.json").read_text())["colors"])
    except (OSError, KeyError, ValueError):
        pass
    rgb = lambda h: tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    ink, accent = rgb(c["text"]), rgb(c["accent"])
    if sum(ink) < 384:               # a light theme: its dark ink would vanish on the black screen
        ink = (232, 232, 232)
    if sum(accent) < 330:
        accent = tuple(int(v + (255 - v) * 0.5) for v in accent)
    return ink, accent, rgb(c["peach"])


def tinted(mask, rgb):
    im = Image.new("RGBA", mask.size, rgb + (0,))
    im.putalpha(mask)
    return im


def wordmark(out, ink, accent, size, tracking):
    """One image per letter plus the progress line; returns the script variables."""
    word, k = "ATELIER", 3
    font = ImageFont.truetype(SERIF, size * k)
    adv = [font.getlength(c) / k for c in word]
    x = -(sum(adv) + tracking * (len(word) - 1)) / 2
    lines = [f"LETTERS = {len(word)};"]
    for i, c in enumerate(word):
        w = math.ceil(adv[i]) + 12
        im = Image.new("L", (w * k, round(size * 1.4) * k), 0)
        ImageDraw.Draw(im).text((im.width / 2, size * 1.1 * k), c, font=font, fill=255, anchor="ms")
        tinted(im.resize((w, im.height // k), Image.LANCZOS), ink).save(out / f"letter{i}.png", optimize=True)
        lines.append(f"LETTER_X[{i}] = {x + adv[i] / 2:.1f};")
        x += adv[i] + tracking
    Image.new("RGBA", (240, 2), accent + (255,)).save(out / "line.png")
    return "\n".join(lines) + "\n"


def summit(out):
    ink, accent, warm = palette()
    rnd = random.Random(7)
    W, H, top = 1920, 1080, 400                          # the sky above `top` is plain black: leave it out
    art = Image.open(HERE / "summit.webp").convert("RGB").resize((W, H), Image.LANCZOS)
    # fade every edge to true black, so the picture has no border on a wider or taller screen
    edge = Image.new("L", (W, H), 0)
    ImageDraw.Draw(edge).rectangle((130, 0, W - 130, H - 60), fill=255)
    edge = edge.filter(ImageFilter.GaussianBlur(50))
    art = ImageChops.multiply(art, Image.merge("RGB", [edge] * 3))

    # first light: the same painting, its bright snow lit warm, strongest at the summit
    tone = [1.0 + 0.75 * (v / 255 - sum(warm) / 765) * 2 for v in warm]
    lit = Image.merge("RGB", [ch.point(lambda v, k=k: min(255, int(v * k * 1.18 + (v / 255) ** 2 * 40)))
                              for ch, k in zip(art.split(), tone)])
    halo = Image.new("L", (1100, 800), 0)                # the glow that rises behind the peak
    ImageDraw.Draw(halo).ellipse((360, 250, 740, 550), fill=190)
    tinted(halo.filter(ImageFilter.GaussianBlur(95)), warm).save(out / "halo.png", optimize=True)
    reach = Image.new("L", (W, H), 0)
    ImageDraw.Draw(reach).ellipse((W / 2 - 800, 180, W / 2 + 800, 1010), fill=255)
    reach = reach.filter(ImageFilter.GaussianBlur(110))

    box = (0, top, W, H)
    # The rock is solid; everything around it (sky, haze, far hills) is light on black, so its
    # brightness becomes its opacity and the stars and the glow behind shine through.
    ridge = [(0.2, 0.765), (0.265, 0.705), (0.341, 0.645), (0.389, 0.617), (0.42, 0.578), (0.5, 0.472), (0.541, 0.521),
             (0.6, 0.597), (0.634, 0.64), (0.676, 0.666), (0.755, 0.745), (0.8, 0.8), (0.6, 0.9), (0.35, 0.9)]
    rock = Image.new("L", (W, H), 0)
    ImageDraw.Draw(rock).polygon([(x * W, y * H) for x, y in ridge], fill=255)
    rock = rock.filter(ImageFilter.GaussianBlur(5)).crop(box)

    def cut(im, mask):
        im = im.crop(box)
        a = Image.composite(Image.new("L", rock.size, 255), im.convert("L"), rock)
        # colour = light / opacity, so the seam between the two can't show
        ch = [ImageMath.lambda_eval(lambda g: g["convert"](g["min"](g["c"] * 255 / g["max"](g["a"], 1), 255), "L"), c=c, a=a)
              for c in im.split()]
        return Image.merge("RGBA", ch + [ImageChops.multiply(a, mask.crop(box))])
    cut(art, Image.new("L", (W, H), 255)).save(out / "night.png", optimize=True)
    grey = lit.convert("L")                              # the haze around the rock: purely the warm hue
    haze = Image.merge("RGB", [grey.point(lambda v, c=c: v * c // max(warm)) for c in warm])
    full = Image.new("L", (W, H), 0)
    full.paste(rock, (0, top))
    lit = Image.composite(lit, haze, full)
    cut(lit, reach).save(out / "dawn.png", optimize=True)

    for i, (w, h) in enumerate(((1500, 210), (1300, 170))):   # two soft banks of mist
        m = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(m)
        for _ in range(26):
            x, y = rnd.uniform(w * 0.2, w * 0.8), rnd.gauss(h / 2, h * 0.07)
            rx, ry = rnd.uniform(60, 170), rnd.uniform(6, 20)
            d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=rnd.randint(50, 120))
        tinted(m.filter(ImageFilter.GaussianBlur(24)).point(lambda v: int(v * 0.5)), (200, 200, 200)).save(
            out / f"mist{i}.png", optimize=True)

    for i, (r, b) in enumerate(((1.1, 0.5), (1.7, 0.9))):
        k = 8
        m = Image.new("L", (12 * k, 12 * k), 0)
        c = 6 * k
        ImageDraw.Draw(m).ellipse((c - r * k, c - r * k, c + r * k, c + r * k), fill=255)
        tinted(m.filter(ImageFilter.GaussianBlur(b * k)).resize((12, 12), Image.LANCZOS), (235, 238, 245)).save(out / f"star{i}.png")
    stars = []
    while len(stars) < 66:
        x, y = rnd.uniform(-900, 900), rnd.uniform(-510, 90)
        if y > -110 + abs(x) * 0.32 or (abs(x) < 330 and -320 < y < -120):      # not on the rock or the name
            continue
        if all(math.hypot(x - a, y - b) > 45 for a, b in stars):
            stars.append((x, y))
    lines = [f"STARS = {len(stars)};"]
    for i, (x, y) in enumerate(stars):
        lines.append(f"STAR_X[{i}] = {x:.0f}; STAR_Y[{i}] = {y:.0f}; STAR_K[{i}] = {int(rnd.random() < 0.25)}; STAR_S[{i}] = {rnd.randint(12, 30)};")
    return ("\n".join(lines) + f"\nART_Y = {top / 2:.0f};\nWORD_Y = -235;\nLINE_Y = -165;\nWORD_START = 30;\n"
            + wordmark(out, ink, accent, 76, 14), ["wordmark.script", "summit.script"])


def custom(out, clip, once):
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is needed to turn a clip into a boot animation")
    # shrink until it fits: these frames go into the boot image, and a big one boots slower
    for height in (720, 540, 432, 360, 270):
        for f in out.glob("frame*.png"):
            f.unlink()
        vf = (f"fps={CLIP_FPS},scale=w=1280:h={height}:force_original_aspect_ratio=decrease:flags=lanczos,"
              "split[a][b];[a]palettegen=max_colors=255:reserve_transparent=0[p];[b][p]paletteuse=dither=bayer:bayer_scale=4")
        r = subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-t", str(CLIP_SECONDS), "-i", str(clip), "-an",
                            "-filter_complex", "[0:v]" + vf, "-start_number", "0", str(out / "frame%d.png")],
                           capture_output=True, text=True)
        frames = list(out.glob("frame*.png"))
        if r.returncode or not frames:
            sys.exit(f"ffmpeg could not read {clip}: {r.stderr.strip()[-300:]}")
        size = sum(f.stat().st_size for f in frames)
        if size <= CLIP_BUDGET:
            break
    else:
        sys.exit(f"The clip is still {size >> 20} MB as frames; use a shorter or simpler one")
    print(f"{len(frames)} frames, up to {height} px high, {size / 1048576:.1f} MB")
    return f"FRAMES = {len(frames)};\nFPS = {CLIP_FPS};\nLOOP = {0 if once else 1};\n", ["custom.script"]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("style", help="summit, or a video/GIF file")
    ap.add_argument("out", type=Path)
    ap.add_argument("--once", action="store_true", help="a clip plays once and holds its last frame")
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    if a.style == "summit":
        head, parts = summit(a.out)
    elif Path(a.style).is_file():
        head, parts = custom(a.out, Path(a.style).resolve(), a.once)
    else:
        sys.exit(f"{a.style}: not a style (summit) and not a file")
    script = (HERE / "common.script").read_text() + head + "\n" + "".join((HERE / p).read_text() for p in parts)
    (a.out / f"{NAME}.script").write_text(script)
    d = f"/usr/share/plymouth/themes/{NAME}"
    (a.out / f"{NAME}.plymouth").write_text(
        f"[Plymouth Theme]\nName=Atelier\nDescription=Atelier boot animation ({Path(a.style).name})\nModuleName=script\n\n"
        f"[script]\nImageDir={d}\nScriptFile={d}/{NAME}.script\n")


if __name__ == "__main__":
    main()
