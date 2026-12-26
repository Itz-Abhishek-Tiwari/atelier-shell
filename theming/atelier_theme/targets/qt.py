"""Qt/KDE apps: the qt6ct/qt5ct palette and kdeglobals (+ color-schemes/Atelier.colors).
"""
from ..colour import hex6, rgb
from ..core import CONF, HOME, write
from ..system import MONO_FONT, UI_FONT, icon_theme, ini_merge, qt_font, qt_style


def qt_roles(t, c, state):
    """22 QPalette roles for qt6ct, in QPalette::ColorRole order."""
    def q(h, a=0xFF): return f"#{a:02x}{hex6(h)}"
    text = {"active": c["text"], "inactive": c["overlay1"], "disabled": c["overlay0"]}[state]
    hi = c["accentFill"] if state != "disabled" else c["surface0"]
    return [
        q(text), q(c["surface1"] if state != "disabled" else c["surface0"]), q(c["surface2"]), q(c["surface0"]),
        q(c["crust"]), q(c["mantle"]), q(text), q(c["text"]), q(text),             # WindowText..ButtonText
        q(c["base"]), q(c["mantle"]), q(c["crust"]), q(hi), q(c["onAccent"] if state != "disabled" else c["overlay0"]),
        q(c["blue"]), q(c["lavender"]), q(c["mantle"]), q("#ffffff"),               # Link, LinkVisited, AlternateBase, NoRole
        q(c["base"]), q(c["text"]), q(c["text"], 0x80), q(c["accent"]),             # ToolTipBase/Text, Placeholder, Accent
    ]


def t_qt(t, c):
    """Qt apps (qt6ct platform theme + Fusion): live palette from the theme, KDE colours for KDE apps."""
    colors = "[ColorScheme]\n" + "\n".join(
        f"{state}_colors=" + ", ".join(qt_roles(t, c, state)) for state in ("active", "inactive", "disabled")) + "\n"
    for name in ("qt6ct", "qt5ct"):
        d = CONF / name
        write(d / "colors/atelier.conf", colors)
    icons = icon_theme(t)
    style = qt_style()
    ui, mono = qt_font(*UI_FONT), qt_font(*MONO_FONT)
    # The Fusion fix-up stylesheets only suit Fusion; Breeze draws its own scrollbars/sliders.
    qss = HOME / ".local/share/qt6ct/qss"
    sheets = ", ".join(str(qss / f) for f in ("fusion-fixes.qss", "scrollbar-simple.qss", "sliders-simple.qss", "tooltip-simple.qss")
                       if (qss / f).is_file()) if style == "Fusion" else ""
    ini_merge(CONF / "qt6ct/qt6ct.conf", {
        "Appearance": {"color_scheme_path": str(CONF / "qt6ct/colors/atelier.conf"), "custom_palette": "true",
                       "style": style, "standard_dialogs": "default", "icon_theme": icons},
        "Interface": {"stylesheets": sheets or "@Invalid()"},
        "Fonts": {"general": f'"{ui}"', "fixed": f'"{mono}"'},
    })

    # KDE colour scheme (kdeglobals) so KDE apps such as Dolphin paint with the same palette
    def rgb_s(h): r, g, b = rgb(h); return f"{r},{g},{b}"
    def sect(bg, alt, fg, sel=False):
        return {
            "BackgroundNormal": bg, "BackgroundAlternate": alt, "ForegroundNormal": fg,
            "ForegroundActive": c["accent"], "ForegroundInactive": c["overlay1"], "ForegroundLink": c["blue"],
            "ForegroundVisited": c["lavender"], "ForegroundNegative": c["red"], "ForegroundNeutral": c["yellow"],
            "ForegroundPositive": c["green"], "DecorationFocus": c["accent"], "DecorationHover": c["accent"],
        }
    parts = {
        "Colors:View": sect(c["base"], c["mantle"], c["text"]),
        "Colors:Window": sect(c["mantle"], c["base"], c["text"]),
        "Colors:Button": sect(c["surface0"], c["surface1"], c["text"]),
        "Colors:Selection": {**sect(c["accentFill"], c["accentFill"], c["onAccent"]), "ForegroundActive": c["onAccent"],
                             "ForegroundInactive": c["onAccent"], "ForegroundLink": c["onAccent"], "ForegroundVisited": c["onAccent"],
                             "DecorationFocus": c["accent"], "DecorationHover": c["accent"]},
        "Colors:Tooltip": sect(c["base"], c["mantle"], c["text"]),
        "Colors:Complementary": sect(c["crust"], c["mantle"], c["text"]),
        "Colors:Header": sect(c["mantle"], c["base"], c["text"]),
    }
    # Window-manager colours (KDE apps' own title areas / headers use these)
    wm = {"activeBackground": c["mantle"], "activeForeground": c["text"], "activeBlend": c["mantle"],
          "inactiveBackground": c["crust"], "inactiveForeground": c["overlay1"], "inactiveBlend": c["crust"]}
    colors = {sec: {k: rgb_s(v) for k, v in kv.items()} for sec, kv in parts.items()}
    colors["Colors:Header][Inactive"] = {k: rgb_s(v) for k, v in sect(c["crust"], c["mantle"], c["overlay1"]).items()}
    colors["WM"] = {k: rgb_s(v) for k, v in wm.items()}

    # The colour scheme file itself (what KColorSchemeManager lists)
    scheme = {"General": {"ColorScheme": "Atelier", "Name": "Atelier"}, **colors}
    write(HOME / ".local/share/color-schemes/Atelier.colors",
          "\n\n".join(f"[{s}]\n" + "\n".join(f"{k}={v}" for k, v in kv.items()) for s, kv in scheme.items()) + "\n")

    # kdeglobals: merged, never overwritten. It also stores KDE apps' own settings.
    ini_merge(CONF / "kdeglobals", {
        **scheme,
        "UiSettings": {"ColorScheme": "Atelier"},      # what KDE apps (KColorSchemeManager) read
        "KDE": {"widgetStyle": style},
        "Icons": {"Theme": icons},
        "General": {"ColorScheme": "Atelier", "Name": "Atelier", "font": ui, "fixed": mono,
                    "menuFont": ui, "toolBarFont": ui, "smallestReadableFont": qt_font(UI_FONT[0], 8)},
    })
