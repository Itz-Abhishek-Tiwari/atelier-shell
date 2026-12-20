# Claude handoff — Atelier shell performance

20 December 2026 · Baseline commit `5150c39` plus local edits · Repository `/home/abhishek/Projects/apps/quickshell-atelier`

The user wants Atelier to feel as responsive as Impasto, Caelestia and Noctalia. Start with the delay opening Settings, then investigate the stutter opening an already-loaded Launcher. Capture a baseline before editing. Preserve the user's current appearance and measure each change independently.

## Workspace state

Run `git status --short` and inspect the working diff first. The previous performance pass added one visibility guard in `quickshell/modules/desktop/DesktopWidgets.qml` so a hidden widget stops its exposed-only system polling. Settings, the shell entry point, and the new DesktopCards and WidgetStudioPage files contain in-progress widget work. Build on that version, including the Widget Studio navigation entry. The rEFInd edits and artwork belong to a separate task. The root HANDOFF.md describes an older November polish pass.

## Evidence from the live session

The internal display ran at 1920×1080 and 120.21 Hz, in Normal mode with animation speed 1, shell shadows enabled, and compositor blur at three passes and size 9. One refresh takes about 8.3 ms. The default drawer opening motion takes 500 ms. That duration is intentional and measures something different from a missed frame.

| Observation | Interpretation |
|---|---|
| Median of eight read-only IPC round trips was 31 ms. One System Monitor open took 133 ms cold and 55 ms warm. | Cold construction adds a plausible delay. These times include the command-line client and end when IPC returns. |
| Three warm Launcher opens used 410–470 ms of Quickshell process CPU in the opening 750 ms and 10–20 ms in the next 750 ms. Warm Settings opens used 330–490 ms in the opening interval. | Opening causes a burst even with content resident. CPU time sums all threads. A frame trace is still needed to locate the work on the critical path. |
| With blur on, two Launcher opens used 314 and 376 ms of Hyprland graphics-engine time. With blur off, two used 256 and 285 ms. | Whole-compositor measurements include other windows. Blur is a contributor worth isolating. Its original enabled state was restored and verified. |
| Quickshell's log contained six failed reloads involving DesktopWidgets, followed by successful loads. Errors included “Metric is not a type” and a read-only implicitHeight assignment. | Check fresh reload output after edits. The user journal alone missed these historical failures. |

Only Atelier was benchmarked on this machine. The comparison shells were inspected in source. Presented-frame times, dropped-frame counts, relative FPS, and cold Settings latency still need measurement.

## First patch — build Settings pages on demand

Read `quickshell/modules/settings/SettingsApp.qml`, starting at the page column around line 415. Built-in pages are instantiated together and selected with visibility bindings. Displays runs its initial refresh at construction, About starts a version process when the Settings window becomes visible, and Appearance references a wallpaper preview even if another page was requested. Plugin settings already use a page-specific Loader.

1. Measure a cold open directly into Appearance and a second directly into another page. Check residency with `qs ipc call drawers status`. A closed Settings drawer normally unloads after 180 seconds. A warm reopen measures a different path.
2. Defer construction of unvisited built-in pages. Check dependencies before choosing when to destroy a visited page. In particular, inspect pending writes, confirmation timers, draft fields, and the display settings revert timer. Preserve operations that must finish after navigation. Keep each page’s existing window reference, layout sizing, and visibility semantics.
3. Exercise the sidebar, search navigation, direct IPC opening, Widget Studio, long-page scrolling, close/reopen, and a plugin page if installed. Verify that visiting Appearance does not start the Displays refresh or About version process. Test navigation away from a page with pending work using a reversible or isolated test.
4. Repeat cold and warm measurements under the same conditions. Report first-visible-frame latency if available, IPC round-trip time, and which previously eager work disappeared.

## Second investigation — warm Launcher frames

Start in `quickshell/components/EdgeDrawer.qml` (progress animation, clipping, slide and shadow layers), `quickshell/modules/drawers/DrawerHost.qml` (Wayland surface and input regions), and `hypr/conf/rules.lua` (layer blur). The host maps a full-screen surface during a drawer interaction. Its dimensions alone do not establish the area redrawn each frame. Use a Qt Quick frame trace or presentation timings to locate gaps, and distinguish the GUI thread, render thread and compositor. Compare the same query and background windows across runs. Record the median and slowest frames over multiple opens.

Also inspect `quickshell/components/LazyDrawer.qml`. Opening calls ensure(), which forces a loading component to finish synchronously. Separately, prefetch() stops the unload timer even when the drawer is already loaded and hidden. In that case onLoaded will not fire again to rearm it. Reproduce with two hovers and no open, wait past keepAlive and check residency. Verify cancellation, repeated hover and rapid drawer switching before changing loader behavior.

## Reproduction commands

Run in the active Hyprland session. The open calls briefly display the corresponding panel. Close between trials and let the close animation settle.

```sh
qs list
hyprctl monitors -j
qs ipc call mode get
qs ipc call drawers status
/usr/bin/time -f '%e s' qs ipc call settings open appearance
qs ipc call settings close
/usr/bin/time -f '%e s' qs ipc call launcher open
qs ipc call launcher close
qs log --no-color | tail -60
```

For the CPU comparison, sample fields 14 and 15 of the Quickshell PID's /proc/PID/stat immediately before the open request, at 750 ms from that start, and again at 1500 ms. Convert tick differences to milliseconds using getconf CLK_TCK. For the GPU comparison, take differences of drm-engine-gfx in Hyprland's /proc/PID/fdinfo and count each DRM client once. Record any background activity and the effective blur setting. Keep round-trip, CPU, GPU, and presented-frame measurements labeled separately.

## Reference implementations

- Caelestia’s launcher Loader follows open state and stays active until the exit transition completes. [Launcher wrapper at 2db5a09](https://github.com/caelestia-dots/shell/blob/2db5a09/modules/launcher/Wrapper.qml)
- Impasto empties the inactive results model and deliberately keeps a capture surface built to avoid a flash. These are two different lifetime choices for two different interactions. [Launcher panel](https://github.com/andreumassanet/impasto/blob/311b808/home/.config/quickshell/bar/island/LauncherPanel.qml) · [Shell at 311b808](https://github.com/andreumassanet/impasto/blob/311b808/home/.config/quickshell/shell.qml)
- Noctalia checks dirty layout, paint and animation state in its native Wayland frame callback and records timing counters. [Surface implementation at 8bad26b](https://github.com/noctalia-dev/noctalia/blob/8bad26b/lib/wayland/surface.cpp)

Return the focused diff, the interactions tested, fresh runtime errors if any, and before/after measurements with the display and settings used. Identify which reported symptoms still need reproduction.
