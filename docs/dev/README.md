# Working on Atelier

How the pieces fit, and what to touch for the common changes. [CONTEXT.md](../../CONTEXT.md)
says where each area starts; this page is the recipes. Run `bash setup/check.sh --repo` before
committing: it runs every check named below, and CI runs it on each push
([.github/workflows/check.yml](../../.github/workflows/check.yml)).

The repo is also the live config (`~/.config/quickshell` and `~/.config/hypr` link here), so a
saved QML file reloads the running shell and a saved `hypr/` file reloads Hyprland. A **new**
QML file (a new type) needs a full restart:
`quickshell/scripts/start.sh restart` (it also sets the memory options the shell needs). Errors: `qs log | grep ERROR`.

## Shared pieces

| What | Where | Rule |
|---|---|---|
| Design tokens (colours, type, spacing, motion) | `quickshell/config/AtelierBase.qml` | One copy. The shell, login screen and music app each wrap it in their own `config/Atelier.qml` (symlinked base). Never hard-code a colour or size. |
| Light/dark | `Atelier.isLight` | Read it; nothing passes it in. |
| Paths and scripts | `quickshell/config/Paths.qml` | `Paths.home`, `Paths.script("x.sh")`, … instead of `Quickshell.env("HOME")`. Longer shell commands go in `quickshell/scripts/*.sh`, with values passed as arguments. |
| Settings | `quickshell/config/Settings.qml` → `~/.config/atelier/settings.json` | Defaults live in the `JsonAdapter`. Renaming or moving a key: bump `schemaVersion` and add a step to `migrations`. |

## Add a drawer

1. `quickshell/modules/drawers/FooOverlay.qml`: an `Item` root with an `EdgeDrawer` inside,
   exposing `open(centerY)`, `close()` and `signal closedSignal`.
2. In `quickshell/shell.qml`, inside the drawer layer:
   ```qml
   LazyDrawer { id: fooOverlay; name: "foo"; sourceComponent: Component { FooOverlay { } } }
   ```
   That's all the wiring: the name is what `toggleOverlay("foo")`, `activeOverlay` and
   `qs ipc call drawers toggle foo` use, and closing clears `activeOverlay` by itself.
   `setup/check-drawers.py` fails on any drawer name in the QML that no drawer has.
3. Full restart (new type). Add a dedicated IPC target in `modules/IpcTargets.qml` only if it
   needs extra functions.

A shortcut for it: `bind(mainMod .. " + X", shell("foo toggle"), "Shell · Foo")` in
`hypr/conf/keybinds.lua`, then list `"foo toggle"` in `quickshell/modules/Shortcuts.qml` and its handler
in `modules/IpcTargets.qml` (`targets`). It reaches the running shell directly; `qs ipc call` starts a
process on every press.

## Add a setting

1. A property in the right section of `Settings.qml`'s `JsonAdapter` (the default).
2. A control on its Settings page (`quickshell/modules/settings/*Page.qml`), bound to
   `Settings.<section>.<key>`.
3. **If Hyprland uses it**, in `hypr/atelier-mode.lua`: one line in `M.from_shell` mapping it
   to Hyprland's name, the same default in `M.defaults` (`setup/check-settings.py` fails if
   they differ), and, if it must apply without a reload, the key in `M.apply_live`. The
   consuming `hypr/conf/*.lua` module reads `require("conf.lib").win.<name>`. No Lua is
   generated: Hyprland reads `settings.json` itself, at startup and after each save.

## Add a Settings page

One entry in `basePages` in `quickshell/modules/settings/SettingsApp.qml`
(`{ id, page: "FooPage.qml", group, icon, label, sub, keys }`). The page is a `ColumnLayout` with
an optional `property var win` (the Settings window). It is built the first time it is shown.

## Add a theme or a themed app

- A theme: a JSON palette in `theming/themes/` (and its light/dark `pair`).
- An app: `theming/atelier_theme/targets/<app>.py` with `t_<app>(t, c)` (colours from `c[role]`,
  files via `write()`, reloads via `run()`; return quietly when the app isn't installed), then
  add it to `TARGETS` in `targets/__init__.py`.
- `python3 -I theming/tests/test_golden.py` applies three themes in a throwaway HOME and diffs
  every written file against `theming/tests/golden/`. After an intended change, run it with
  `--update` and read `git diff theming/tests/golden`.

## The checks

| Script | Catches |
|---|---|
| `setup/check-qml.py` | QML syntax errors, unknown types and imports (`qmllint`; types need the shell running once for its build dir) |
| `setup/check-settings.py` | Hyprland defaults that differ from `Settings.qml` |
| `setup/check-drawers.py` | drawer names that match no drawer |
| `setup/check-shortcuts.py` | keybinds and gestures that ask the shell for an action it lacks |
| `setup/check-standins.py` | login screen / music app using a token or component the shared base lacks |
| `theming/tests/test_golden.py` | any change in what the theme engine writes |
| `setup/check.sh` | all of the above, plus shellcheck, Python/Lua syntax, tracked files that should be ignored, and `/home/<you>` paths in tracked files |

## Measuring smoothness

`setup/bench/motion.py` switches workspaces back and forth and reports late and dropped frames, GPU
load and GPU work (load × clock). `--windows` opens and closes a terminal instead. Pass Lua to try
something for one run, then switch mode to undo it:

```bash
setup/bench/motion.py "no shadow" 'hl.config({ decoration = { shadow = { enabled = false } } })'
```

Run it before and after any change to blur, opacity or animations, in Normal mode. Results repeat to
within about 0.2 dropped frames per switch.
