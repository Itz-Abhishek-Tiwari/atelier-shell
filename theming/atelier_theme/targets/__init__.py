"""Every app the engine themes, in the order `apply` runs them. One file per app; add a new
target as targets/<app>.py with a t_<app>(t, c) function and list it in TARGETS below.
"""
from .btop import t_btop
from .cursor import t_cursor
from .discord import t_discord
from .gtk import t_gtk
from .hyprland import t_hyprland
from .nvim import t_nvim
from .qt import t_qt
from .quickshell import t_quickshell
from .spotify import t_spotify
from .starship import t_starship
from .terminals import t_ghostty, t_kitty
from .vscode import t_vscode
from .zed import t_zed
from .zsh import t_zsh


TARGETS = [t_quickshell, t_hyprland, t_cursor, t_kitty, t_ghostty, t_vscode, t_gtk, t_qt, t_starship, t_zsh, t_btop,
           t_spotify, t_discord, t_nvim, t_zed]
