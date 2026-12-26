"""btop: theme 'atelier' (~/.config/btop/themes/atelier.theme), selected in btop.conf.
"""
import re
from ..core import CONF, write


def t_btop(t, c):
    keys = {
        "main_bg": "", "main_fg": c["text"], "title": c["text"], "hi_fg": c["blue"], "selected_bg": c["surface1"],
        "selected_fg": c["blue"], "inactive_fg": c["overlay1"], "graph_text": c["subtext0"], "meter_bg": c["surface1"],
        "proc_misc": c["accent"], "cpu_box": c["accent"], "mem_box": c["green"], "net_box": c["red"], "proc_box": c["blue"],
        "div_line": c["overlay0"], "temp_start": c["green"], "temp_mid": c["yellow"], "temp_end": c["red"],
        "cpu_start": c["teal"], "cpu_mid": c["sapphire"], "cpu_end": c["lavender"], "free_start": c["accent"],
        "free_mid": c["lavender"], "free_end": c["blue"], "cached_start": c["sapphire"], "cached_mid": c["blue"],
        "cached_end": c["lavender"], "available_start": c["peach"], "available_mid": c["red"], "available_end": c["red"],
        "used_start": c["green"], "used_mid": c["teal"], "used_end": c["sky"], "download_start": c["peach"],
        "download_mid": c["red"], "download_end": c["red"], "upload_start": c["green"], "upload_mid": c["teal"],
        "upload_end": c["sky"], "process_start": c["sapphire"], "process_mid": c["lavender"], "process_end": c["accent"],
    }
    write(CONF / "btop/themes/atelier.theme", "\n".join(f'theme[{k}]="{v}"' for k, v in keys.items()) + "\n")
    conf = CONF / "btop/btop.conf"
    s = conf.read_text() if conf.exists() else ""
    for k, v in (("color_theme", '"atelier"'), ("theme_background", "false")):
        s = re.sub(rf"(?m)^{k}\s*=.*$", f"{k} = {v}", s) if re.search(rf"(?m)^{k}\s*=", s) else s + f"{k} = {v}\n"
    write(conf, s)
