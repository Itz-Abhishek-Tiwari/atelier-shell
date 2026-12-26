"""Colour maths: hex/RGB, WCAG contrast, OKLCH, and the derived roles (accentFill, onAccent…).
"""



def hex6(c):
    return c.lstrip("#")[:6].lower()


def rgb(c):
    h = hex6(c)
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def contrast(a, b):
    """WCAG contrast ratio of two #rrggbb colours."""
    def lum(h):
        r, g, b = (_lin(x / 255) for x in rgb(h))
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    x, y = lum(a), lum(b)
    return (max(x, y) + 0.05) / (min(x, y) + 0.05)


def deepen(col, ink, target=4.5):
    """`col`, darkened (same hue and chroma, lower OKLCH lightness) until `ink` on it reaches
    `target` contrast. Used for filled backgrounds (selection, active chips, buttons)."""
    if contrast(col, ink) >= target:
        return col
    L, C, H = oklch_of(*rgb(col))
    out = col
    while L > 0.05 and contrast(out, ink) < target:
        L -= 0.015
        out = oklch_hex(L, C, H)
    return out


def resolved(t):
    """Theme with derived roles: accent (text/icons), accentFill + onAccent (filled backgrounds).
    Text on a filled colour is always the theme's light ink: dark text on a mid-tone accent looked
    muddy (wallpaper themes), so the fill is deepened until the light ink reaches 4.5:1."""
    c = dict(t["colors"])
    c["accent"] = c.get(t.get("accent", "mauve"), t.get("accent", "#cba6f7"))
    c["onAccent"] = c["text"] if t["variant"] == "dark" else c["base"]
    c["accentFill"] = deepen(c["accent"], c["onAccent"])
    c["redFill"] = deepen(c["red"], c["onAccent"])
    # The shell's own selection look (Quickshell, greeter). A raw accent as a big fill shouted
    # (Gruvbox yellow, Latte violet) or went chalky (Nord frost), so:
    #   selected / onSelected   tonal: a quiet accent-tinted container + accent-tinted ink
    #   primary / onPrimary     solid: the accent with lightness and chroma tamed, for the one
    #                           strong action of a view (buttons, switch tracks)
    dark = t["variant"] == "dark"
    for role, pre in (("accent", ""), ("red", "red")):
        sel, on = tonal(c[role], c["base"], dark)
        c[pre + ("Selected" if pre else "selected")] = sel
        c[pre + ("OnSelected" if pre else "onSelected")] = on
    c["primary"], c["onPrimary"] = primary(c["accent"], c["base"], dark)
    c["accent2"] = companion(c, t.get("accent", "mauve"))
    return c


def _fit(L, C, H, other, target, step):
    """Move lightness by `step` until #(L,C,H) reaches `target` contrast with `other`."""
    out = oklch_hex(L, C, H)
    while contrast(out, other) < target:
        L += step
        if not 0.03 < L < 0.97:
            break
        out = oklch_hex(L, C, H)
    return out


def tonal(col, base, dark):
    """(container, ink) for a selected item: the colour's hue at low chroma, a few steps off the
    base, with ink of the same hue that reads at 7:1 (4.5:1 at worst)."""
    _, C, H = oklch_of(*rgb(col))
    bL = oklch_of(*rgb(base))[0]
    if dark:
        bg = oklch_hex(min(max(bL + 0.11, 0.31), 0.40), min(C * 0.55, 0.06), H)
        ink = _fit(0.88, min(C * 0.9, 0.09), H, bg, 7, 0.015)
    else:
        bg = oklch_hex(max(min(bL - 0.07, 0.90), 0.84), min(C * 0.5, 0.06), H)
        ink = _fit(0.40, min(C, 0.13), H, bg, 7, -0.015)
    return bg, ink


def primary(col, base, dark):
    """(fill, ink) for a solid action: the accent kept recognisable, its lightness held in a band
    and chroma capped so it never glares; ink is near-black (dark) or near-white (light)."""
    L, C, H = oklch_of(*rgb(col))
    C = min(C, 0.13)
    if dark:
        fill = oklch_hex(min(max(L, 0.70), 0.80), C, H)
        ink = _fit(0.22, min(C, 0.04), H, fill, 4.5, -0.02)
    else:
        fill = oklch_hex(min(max(L, 0.46), 0.56), C, H)
        ink = oklch_hex(0.985, 0.01, H)
        while contrast(fill, ink) < 4.5:
            L2, C2, H2 = oklch_of(*rgb(fill))
            fill = oklch_hex(L2 - 0.015, C2, H2)
    return fill, ink


def companion(c, accent_role):
    """A second role for two-tone accents (the window-border gradient): the palette colour
    30-90 degrees of hue away from the accent with the closest lightness, so the pair is a
    gentle shift (mauve → pink, blue → teal) rather than a clash."""
    aL, aC, aH = oklch_of(*rgb(c["accent"]))
    best, score = c["accent"], None
    for r in ("red", "peach", "yellow", "green", "teal", "sky", "sapphire", "blue", "lavender", "mauve", "pink"):
        if r == accent_role:
            continue
        L, C, H = oklch_of(*rgb(c[r]))
        d = min(abs(H - aH), 360 - abs(H - aH))
        if C < 0.03 or not 30 <= d <= 90:
            continue
        s = abs(L - aL) * 3 + abs(d - 50) / 100
        if score is None or s < score:
            best, score = c[r], s
    return best


def mix(a, b, t):
    """Blend two hex colours (t = 0 → a, 1 → b)."""
    ra, rb = rgb(a), rgb(b)
    return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(ra, rb))


def _lin(u):
    return u / 12.92 if u <= 0.04045 else ((u + 0.055) / 1.055) ** 2.4


def _gam(u):
    return 12.92 * u if u <= 0.0031308 else 1.055 * u ** (1 / 2.4) - 0.055


def oklch_of(r, g, b):
    import math
    r, g, b = (_lin(x / 255) for x in (r, g, b))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360


def oklch_hex(L, C, H):
    """OKLCH → #rrggbb, reducing chroma until the colour fits sRGB."""
    import math
    for _ in range(40):
        a, b = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
        l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
        m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
        s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
        rgb_ = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
        if all(-1e-4 <= v <= 1.0001 for v in rgb_) or C < 1e-3:
            return "#" + "".join(f"{round(max(0, min(1, _gam(max(0, v)))) * 255):02x}" for v in rgb_)
        C *= 0.92
    return "#808080"
