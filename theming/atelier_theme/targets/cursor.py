"""Pointer theme everywhere: the compositor (live), GTK/GNOME, and XWayland/other apps.
"""
import re
from ..core import CONF, HOME, run, write
from ..system import CURSOR_SIZE, cursor_theme


def t_cursor(t, c):
    """Pointer theme everywhere: the compositor (live), GTK/GNOME, and XWayland/other apps."""
    name = cursor_theme(t)
    run("hyprctl", "setcursor", name, str(CURSOR_SIZE))
    for ini in (CONF / "gtk-3.0/settings.ini", CONF / "gtk-4.0/settings.ini"):
        if ini.exists():
            s = ini.read_text()
            for k, v in (("gtk-cursor-theme-name", name), ("gtk-cursor-theme-size", str(CURSOR_SIZE))):
                s = re.sub(rf"(?m)^{k}=.*$", f"{k}={v}", s) if re.search(rf"(?m)^{k}=", s) else s.rstrip() + f"\n{k}={v}\n"
            ini.write_text(s)
    run("gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", name)
    run("gsettings", "set", "org.gnome.desktop.interface", "cursor-size", str(CURSOR_SIZE))
    # apps that only read the XDG "default" cursor theme (XWayland, some toolkits)
    write(HOME / ".icons/default/index.theme", f"[Icon Theme]\nName=Default\nInherits={name}\n")
