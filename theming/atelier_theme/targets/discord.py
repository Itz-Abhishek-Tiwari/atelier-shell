"""Discord clients with theme folders (Vesktop/Vencord, Equicord, Legcord, BetterDiscord).
"""
import json
from ..colour import deepen, rgb
from ..core import CONF, write


DISCORD_DIRS = ["vesktop", "Vencord", "equibop", "Equicord", "legcord", "BetterDiscord"]


def t_discord(t, c):
    """Discord clients with theme folders (Vesktop/Vencord, Equicord, Legcord, BetterDiscord)."""
    dark = t["variant"] == "dark"
    r = lambda k: ", ".join(map(str, rgb(c[k])))
    css = f"""/**
 * @name Atelier
 * @author atelier-theme
 * @description Follows the system Atelier theme ({t["name"]}). Generated — edits are overwritten.
 * @version 1.0.0
 */
:root, .theme-dark, .theme-light, .theme-darker, .theme-midnight, .visual-refresh {{
  --atelier-accent: {c["accent"]};
  /* visual-refresh surfaces */
  --background-base-lowest: {c["crust"]} !important;
  --background-base-lower: {c["mantle"]} !important;
  --background-base-low: {c["mantle"]} !important;
  --background-surface-high: {c["surface0"]} !important;
  --background-surface-higher: {c["surface0"]} !important;
  --background-surface-highest: {c["surface1"]} !important;
  --chat-background-default: {c["base"]} !important;
  --app-frame-background: {c["crust"]} !important;
  --bg-base-primary: {c["base"]} !important;
  --bg-base-secondary: {c["mantle"]} !important;
  --bg-base-tertiary: {c["crust"]} !important;
  --bg-surface-overlay: {c["mantle"]} !important;
  --bg-surface-raised: {c["surface0"]} !important;
  --modal-background: {c["base"]} !important;
  --modal-footer-background: {c["mantle"]} !important;
  --input-background: {c["surface0"]} !important;
  --chat-input-container-background: {c["surface0"]} !important;
  /* legacy surfaces */
  --background-primary: {c["base"]} !important;
  --background-secondary: {c["mantle"]} !important;
  --background-secondary-alt: {c["crust"]} !important;
  --background-tertiary: {c["crust"]} !important;
  --background-floating: {c["mantle"]} !important;
  --background-nested-floating: {c["surface0"]} !important;
  --background-accent: {c["surface1"]} !important;
  --background-mobile-primary: {c["base"]} !important;
  --background-mobile-secondary: {c["mantle"]} !important;
  --channeltextarea-background: {c["surface0"]} !important;
  --deprecated-card-bg: {c["surface0"]} !important;
  --background-mod-subtle: rgba({r("overlay0")}, .12) !important;
  --background-mod-normal: rgba({r("overlay0")}, .2) !important;
  --background-mod-strong: rgba({r("overlay0")}, .3) !important;
  --background-modifier-hover: rgba({r("overlay0")}, .14) !important;
  --background-modifier-active: rgba({r("overlay0")}, .22) !important;
  --background-modifier-selected: rgba({r("overlay0")}, .28) !important;
  --background-modifier-accent: rgba({r("overlay0")}, .2) !important;
  --border-subtle: rgba({r("overlay0")}, .18) !important;
  --border-normal: rgba({r("overlay0")}, .26) !important;
  --border-strong: rgba({r("overlay0")}, .36) !important;
  /* text */
  --text-default: {c["text"]} !important;
  --text-normal: {c["text"]} !important;
  --text-strong: {c["text"]} !important;
  --text-subtle: {c["subtext0"]} !important;
  --text-muted: {c["overlay1"]} !important;
  --text-link: {c["blue"]} !important;
  --text-positive: {c["green"]} !important;
  --text-warning: {c["yellow"]} !important;
  --text-danger: {c["red"]} !important;
  --text-brand: {c["accent"]} !important;
  --header-primary: {c["text"]} !important;
  --header-secondary: {c["subtext0"]} !important;
  --channels-default: {c["overlay1"]} !important;
  --channel-icon: {c["overlay1"]} !important;
  --interactive-normal: {c["subtext0"]} !important;
  --interactive-hover: {c["text"]} !important;
  --interactive-active: {c["text"]} !important;
  --interactive-muted: {c["surface2"]} !important;
  --icon-default: {c["subtext0"]} !important;
  --icon-strong: {c["text"]} !important;
  --icon-muted: {c["overlay0"]} !important;
  /* accent */
  --brand-experiment: {c["accent"]} !important;
  --brand-500: {c["accent"]} !important;
  --brand-560: {c["accent"]} !important;
  --brand-600: {c["accent"]} !important;
  --button-filled-brand-background: {c["accentFill"]} !important;
  --button-filled-brand-background-hover: {deepen(c["lavender"] if c["accent"] != c["lavender"] else c["blue"], c["onAccent"])} !important;
  --button-filled-brand-text: {c["onAccent"]} !important;
  --control-brand-foreground: {c["accent"]} !important;
  --control-brand-foreground-new: {c["accent"]} !important;
  --mention-foreground: {c["accent"]} !important;
  --mention-background: rgba({r("accent")}, .14) !important;
  --info-positive-foreground: {c["green"]} !important;
  --info-warning-foreground: {c["yellow"]} !important;
  --info-danger-foreground: {c["red"]} !important;
  --status-positive: {c["green"]} !important;
  --status-warning: {c["yellow"]} !important;
  --status-danger: {c["red"]} !important;
  --scrollbar-auto-thumb: {c["surface1"]} !important;
  --scrollbar-thin-thumb: {c["surface1"]} !important;
  --scrollbar-auto-track: transparent !important;
}}
.theme-light, .theme-dark {{ color-scheme: {"dark" if dark else "light"}; }}
::selection {{ background: rgba({r("accent")}, .32); }}
"""
    for name in DISCORD_DIRS:
        base = CONF / name
        if not base.is_dir():
            continue
        tdir = base / "themes"
        write(tdir / "atelier.theme.css", css)
        # Vencord-based clients: switch the theme on (merge, keep any other enabled themes)
        sf = base / "settings/settings.json"
        if sf.exists():
            try:
                s = json.loads(sf.read_text())
                en = s.setdefault("enabledThemes", [])
                if "atelier.theme.css" not in en:
                    en.append("atelier.theme.css")
                    write(sf, json.dumps(s, indent=4))
            except Exception:
                pass
