"""atelier-theme — one palette, applied everywhere.

    atelier-theme list            JSON list of themes (used by the Quickshell picker)
    atelier-theme current         id of the active theme
    atelier-theme apply <id>      apply a theme system-wide
    atelier-theme toggle-mode     switch between the light and dark side of the theme
    atelier-theme qt              re-apply only the Qt/KDE part (qt6ct + kdeglobals) of the current theme,
                                  e.g. after a Plasma session reset kdeglobals to its own colours
    atelier-theme setup           one-time: install the VS Code theme extensions
    atelier-theme wallpaper [img] regenerate wallpaper-dark/-light from the wallpaper (re-applies if active)

Themes are JSON files in <repo>/theming/themes/ and ~/.config/atelier/themes/.
Targets: Quickshell, Hyprland, kitty, Ghostty, VS Code (+ Antigravity), GTK 3/4 +
gsettings (GNOME apps), Qt/KDE apps (qt6ct palette + kdeglobals), starship, zsh (syntax highlighting, autosuggestions, fzf, bat), btop,
Spotify (spicetify theme 'atelier'), Discord (Vesktop/Vencord/Equicord/Legcord/BetterDiscord theme),
Zed (theme 'Atelier').
"""
import shutil
import subprocess
import sys
from .colour import resolved
from .core import state, themes
from .engine import apply, cmd_list, toggle_mode
from .targets.qt import t_qt
from .wallpaper import cmd_wallpaper


def setup():
    """Install every theme's VS Code extension + the minimal icon themes (one-time, needs network)."""
    exts = sorted({(t.get("vscode") or {}).get("extension") for t in themes().values()} - {None, ""})
    exts += ["miguelsolorio.symbols", "miguelsolorio.fluent-icons"]   # file icons + product icons
    for editor in ("code", "antigravity"):
        if not shutil.which(editor):
            continue
        try:
            have = subprocess.run([editor, "--list-extensions"], capture_output=True, text=True, timeout=60).stdout.lower().split()
        except Exception:
            have = []
        for e in exts:
            if e.lower() not in have:
                print(f"{editor}: installing {e}", flush=True)
                subprocess.run([editor, "--install-extension", e], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return
    cmd = sys.argv[1]
    if cmd == "list":
        cmd_list()
    elif cmd == "current":
        print(state().get("current", ""))
    elif cmd == "apply" and len(sys.argv) > 2:
        apply(sys.argv[2])
    elif cmd == "toggle-mode":
        toggle_mode()
    elif cmd == "qt":
        tid = state().get("current", "")
        ts = themes()
        if tid in ts:
            t_qt(ts[tid], resolved(ts[tid]))
    elif cmd == "wallpaper":
        args = [a for a in sys.argv[2:] if a != "--force"]
        cmd_wallpaper(args[0] if args else None, "--force" in sys.argv)
    elif cmd == "setup":
        setup()
    else:
        print(__doc__)
