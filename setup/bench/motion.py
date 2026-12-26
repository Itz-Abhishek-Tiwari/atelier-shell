#!/usr/bin/env python3
"""How smooth is the desktop while it moves? Switches workspaces back and forth and reports late
frames and GPU load.

    setup/bench/motion.py [--runs N] [--json] [--windows] [label] ['lua for hyprctl eval' …]

--windows opens and closes a terminal (kitty) instead. Needs windows on two workspaces. Any lua given is applied first (for A/B tests; undo it by
re-applying the mode). "late" = a gap of more than 1.5 refresh intervals between two shown frames
while the animation runs; GPU work = busy % × clock, which unlike busy % alone can be compared
between runs at different clocks. Leaves you on the workspace you started from.
"""
import glob
import json
import os
import re
import subprocess
import sys
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
WINDOW = 0.55     # seconds after a switch that count as "moving"


def hypr(*a):
    return subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout


def main():
    a = sys.argv[1:]
    runs = int(a[a.index("--runs") + 1]) if "--runs" in a else 12
    as_json = "--json" in a
    rest = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or a[i - 1] != "--runs")]
    label = rest[0] if rest else "motion"
    for lua in rest[1:]:
        out = hypr("eval", lua).strip()
        if out != "ok":
            sys.exit(f"eval failed: {out}")
    start = json.loads(hypr("activeworkspace", "-j"))["id"]
    used = [w["id"] for w in json.loads(hypr("workspaces", "-j")) if w["windows"] > 0 and w["id"] > 0 and w["id"] != start]
    windows = "--windows" in a
    if not used and not windows:
        sys.exit("needs windows on another workspace")
    other = used[-1] if used else start
    hz = next(m["refreshRate"] for m in json.loads(hypr("monitors", "-j")) if m["focused"])
    busy = next(iter(glob.glob("/sys/class/drm/card*/device/gpu_busy_percent")), None)
    clock = next(iter(glob.glob(os.path.dirname(busy) + "/hwmon/hwmon*/freq1_input")), None) if busy else None

    frames, gpu, live = [], [], True
    probe = subprocess.Popen(["quickshell", "-p", os.path.join(HERE, "frames.qml")], stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, text=True)

    def read():
        for line in probe.stdout:
            m = re.search(r"F (\d{13})", line)
            if m:
                frames.append(int(m.group(1)))

    def sample():
        while live and busy:
            try:
                gpu.append((time.time() * 1000, int(open(busy).read()), int(open(clock).read()) / 1e6 if clock else 0))
            except OSError:
                pass
            time.sleep(0.01)

    threading.Thread(target=read, daemon=True).start()
    marks, term = [], None
    try:
        time.sleep(2.5)
        threading.Thread(target=sample, daemon=True).start()
        for i in range(runs * 2):
            marks.append(time.time() * 1000)
            if not windows:
                # what the shortcut runs, so it includes the blur rest (conf/motion.lua)
                out = hypr("dispatch", 'atelier_bind_action("SUPER + %d")' % ((other if i % 2 == 0 else start) % 10))
                if out.strip() != "ok":
                    sys.exit(f"dispatch failed: {out}")
                time.sleep(0.9)
            elif i % 2 == 0:
                term = subprocess.Popen(["kitty", "--class", "atelier-bench", "sleep", "20"], stderr=subprocess.DEVNULL)
                for _ in range(200):      # count from when it appears, not from when it starts loading
                    if "atelier-bench" in hypr("clients"):
                        break
                    time.sleep(0.01)
                marks[-1] = time.time() * 1000
                time.sleep(0.9)
            else:
                term.terminate()
                time.sleep(0.9)
    finally:
        live = False
        probe.terminate()
        if term and term.poll() is None:
            term.terminate()
        hypr("dispatch", "hl.dsp.focus({ workspace = %d })" % start)

    def moving(t):
        return any(m <= t <= m + WINDOW * 1000 for m in marks)

    step = 1000 / hz
    gaps = [b - x for x, b in zip(frames, frames[1:]) if moving(x)]
    if not gaps:
        sys.exit("no frames seen (did the probe start?)")
    late = [g for g in gaps if g > 1.5 * step]
    dropped = sum(round(g / step) - 1 for g in late)
    g = [(b, c) for t, b, c in gpu if moving(t)]
    r = {"label": label, "fps": round(1000 * len(gaps) / sum(gaps), 1), "late_pct": round(100 * len(late) / len(gaps), 1),
         "dropped_per_switch": round(dropped / len(marks), 1), "worst_ms": max(gaps),
         "gpu_busy": round(sum(b for b, _ in g) / max(1, len(g))), "gpu_mhz": round(sum(c for _, c in g) / max(1, len(g))),
         "gpu_work": round(sum(b * c / 100 for b, c in g) / max(1, len(g)))}
    print(json.dumps(r) if as_json else
          "{label:<34} {fps:>6} fps  late {late_pct:>5}%  dropped/switch {dropped_per_switch:>5}  worst {worst_ms:>3} ms  "
          "gpu {gpu_busy:>3}% @ {gpu_mhz:>4} MHz  work {gpu_work:>4}".format(**r))


if __name__ == "__main__":
    main()
