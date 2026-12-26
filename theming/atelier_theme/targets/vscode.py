"""VS Code and Antigravity: the matching theme extension, or Default Modern with the palette as colour overrides.
"""
import json
import re
from pathlib import Path
from ..colour import hex6, mix
from ..core import CONF


def vscode_colors(t, c):
    """Calm, borderless VS Code chrome from the palette: one surface (base) for editor, sidebar,
    panel, tabs, title and status bar, hairline separators, floating widgets on mantle, the
    accent only for focus marks. Applied over any colour theme (workbench.colorCustomizations)."""
    dark = t["variant"] == "dark"
    A = lambda role, a: "#" + hex6(c[role]) + a          # role colour with alpha
    none = "#00000000"
    hair = A("surface0", "cc" if dark else "ff")
    base, mantle = c["base"], c["mantle"]
    col = {
        "focusBorder": none, "contrastBorder": none, "foreground": c["subtext1"],
        "descriptionForeground": c["overlay1"], "disabledForeground": c["overlay0"],
        "icon.foreground": c["subtext0"], "errorForeground": c["red"],
        "widget.shadow": "#00000055" if dark else "#00000018", "widget.border": hair,
        "selection.background": A("accent", "40"), "sash.hoverBorder": c["accent"],
        "textLink.foreground": c["accent"], "textLink.activeForeground": c["accent"],
        "window.activeBorder": base, "window.inactiveBorder": base,
        # title bar + command centre
        "titleBar.activeBackground": base, "titleBar.inactiveBackground": base,
        "titleBar.activeForeground": c["subtext0"], "titleBar.inactiveForeground": c["overlay0"],
        "titleBar.border": hair,
        "commandCenter.background": A("surface0", "70"), "commandCenter.border": none,
        "commandCenter.foreground": c["subtext0"], "commandCenter.activeBackground": c["surface0"],
        "commandCenter.activeForeground": c["text"], "commandCenter.inactiveBorder": none,
        # activity bar (side or top)
        "activityBar.background": base, "activityBar.foreground": c["text"],
        "activityBar.inactiveForeground": c["overlay0"], "activityBar.border": hair,
        "activityBar.activeBorder": c["accent"], "activityBar.activeBackground": none,
        "activityBarTop.foreground": c["text"], "activityBarTop.inactiveForeground": c["overlay0"],
        "activityBarTop.activeBorder": c["accent"],
        "activityBarBadge.background": c["accentFill"], "activityBarBadge.foreground": c["onAccent"],
        # side bar + lists
        "sideBar.background": base, "sideBar.foreground": c["subtext0"], "sideBar.border": hair,
        "sideBarTitle.foreground": c["subtext0"], "sideBarSectionHeader.background": base,
        "sideBarSectionHeader.foreground": c["subtext1"], "sideBarSectionHeader.border": none,
        "list.activeSelectionBackground": A("surface0", "d0"), "list.activeSelectionForeground": c["text"],
        "list.inactiveSelectionBackground": A("surface0", "80"), "list.inactiveSelectionForeground": c["text"],
        "list.hoverBackground": A("surface0", "60"), "list.hoverForeground": c["text"],
        "list.focusOutline": none, "list.focusAndSelectionOutline": none, "list.inactiveFocusOutline": none,
        "list.highlightForeground": c["accent"], "list.dropBackground": A("accent", "20"),
        "tree.indentGuidesStroke": A("surface1", "90"), "tree.inactiveIndentGuidesStroke": A("surface0", "90"),
        # editor groups + tabs: no boxes, a thin accent line under the active tab
        "editorGroupHeader.tabsBackground": base, "editorGroupHeader.tabsBorder": none,
        "editorGroupHeader.noTabsBackground": base, "editorGroup.border": hair,
        "editorGroup.dropBackground": A("accent", "18"),
        "tab.activeBackground": base, "tab.inactiveBackground": base, "tab.hoverBackground": A("surface0", "50"),
        "tab.activeForeground": c["text"], "tab.inactiveForeground": c["overlay1"],
        "tab.unfocusedActiveForeground": c["subtext0"], "tab.unfocusedInactiveForeground": c["overlay0"],
        "tab.border": none, "tab.activeBorderTop": none, "tab.unfocusedActiveBorderTop": none,
        "tab.activeBorder": c["accent"], "tab.unfocusedActiveBorder": none,
        "tab.activeModifiedBorder": c["accent"], "tab.inactiveModifiedBorder": A("accent", "80"),
        "breadcrumb.background": base, "breadcrumb.foreground": c["overlay1"],
        "breadcrumb.focusForeground": c["text"], "breadcrumb.activeSelectionForeground": c["accent"],
        # editor
        "editor.background": base, "editor.foreground": c["text"],
        "editor.lineHighlightBackground": A("surface0", "55"), "editor.lineHighlightBorder": none,
        "editor.selectionBackground": A("accent", "38"), "editor.inactiveSelectionBackground": A("accent", "1c"),
        "editor.selectionHighlightBackground": A("accent", "1c"),
        "editor.wordHighlightBackground": A("surface1", "60"), "editor.wordHighlightStrongBackground": A("surface1", "90"),
        "editor.findMatchBackground": A("peach", "55"), "editor.findMatchHighlightBackground": A("peach", "28"),
        "editor.rangeHighlightBackground": A("surface0", "60"),
        "editorCursor.foreground": c["accent"],
        "editorLineNumber.foreground": A("overlay0", "b0"), "editorLineNumber.activeForeground": c["subtext1"],
        "editorIndentGuide.background1": A("surface0", "b0"), "editorIndentGuide.activeBackground1": c["surface2"],
        "editorWhitespace.foreground": A("overlay0", "60"), "editorRuler.foreground": A("surface0", "b0"),
        "editorBracketMatch.background": A("surface1", "70"), "editorBracketMatch.border": none,
        "editorGutter.background": base, "editorGutter.addedBackground": c["green"],
        "editorGutter.modifiedBackground": c["blue"], "editorGutter.deletedBackground": c["red"],
        "editorOverviewRuler.border": none, "editorOverviewRuler.background": base,
        "editorError.foreground": c["red"], "editorWarning.foreground": c["yellow"],
        "editorInfo.foreground": c["blue"], "editorHint.foreground": c["teal"],
        "editorInlayHint.background": A("surface0", "80"), "editorInlayHint.foreground": c["overlay1"],
        "editorCodeLens.foreground": c["overlay0"], "editorLink.activeForeground": c["accent"],
        "editorStickyScroll.background": base, "editorStickyScroll.border": hair,
        "editorStickyScrollHover.background": c["surface0"], "minimap.background": base,
        # floating widgets
        "editorWidget.background": mantle, "editorWidget.border": hair, "editorWidget.foreground": c["text"],
        "editorSuggestWidget.background": mantle, "editorSuggestWidget.border": hair,
        "editorSuggestWidget.foreground": c["subtext1"], "editorSuggestWidget.selectedBackground": c["surface0"],
        "editorSuggestWidget.selectedForeground": c["text"], "editorSuggestWidget.highlightForeground": c["accent"],
        "editorHoverWidget.background": mantle, "editorHoverWidget.border": hair,
        "quickInput.background": mantle, "quickInput.foreground": c["text"], "quickInputTitle.background": mantle,
        "quickInputList.focusBackground": c["surface0"], "quickInputList.focusForeground": c["text"],
        "quickInputList.focusIconForeground": c["text"],
        "pickerGroup.foreground": c["accent"], "pickerGroup.border": hair,
        "menu.background": mantle, "menu.foreground": c["text"], "menu.border": hair,
        "menu.selectionBackground": c["surface0"], "menu.selectionForeground": c["text"],
        "menu.separatorBackground": hair, "menubar.selectionBackground": c["surface0"],
        "notifications.background": mantle, "notifications.border": hair,
        "notificationCenterHeader.background": mantle, "notificationToast.border": hair,
        "peekView.border": c["accent"], "peekViewEditor.background": mantle, "peekViewResult.background": mantle,
        "peekViewTitle.background": mantle, "peekViewEditor.matchHighlightBackground": A("peach", "40"),
        "peekViewResult.matchHighlightBackground": A("peach", "40"),
        "peekViewResult.selectionBackground": c["surface0"],
        # controls
        "input.background": A("surface0", "90"), "input.border": none, "input.foreground": c["text"],
        "input.placeholderForeground": c["overlay0"], "inputOption.activeBorder": none,
        "inputOption.activeBackground": A("accent", "30"), "inputOption.activeForeground": c["text"],
        "dropdown.background": mantle, "dropdown.border": hair, "dropdown.foreground": c["text"],
        "dropdown.listBackground": mantle,
        "button.background": c["accentFill"], "button.foreground": c["onAccent"],
        "button.hoverBackground": mix(c["accentFill"], c["onAccent"], 0.12), "button.border": none,
        "button.separator": A("text", "40"),
        "button.secondaryBackground": c["surface0"], "button.secondaryForeground": c["text"],
        "button.secondaryHoverBackground": c["surface1"],
        "checkbox.background": c["surface0"], "checkbox.border": none,
        "badge.background": c["accentFill"], "badge.foreground": c["onAccent"],
        "progressBar.background": c["accent"],
        "keybindingLabel.background": c["surface0"], "keybindingLabel.foreground": c["text"],
        "keybindingLabel.border": none, "keybindingLabel.bottomBorder": none,
        "scrollbar.shadow": none, "scrollbarSlider.background": A("overlay0", "30"),
        "scrollbarSlider.hoverBackground": A("overlay0", "50"), "scrollbarSlider.activeBackground": A("overlay0", "70"),
        "settings.headerForeground": c["text"], "settings.modifiedItemIndicator": c["accent"],
        "settings.focusedRowBackground": A("surface0", "40"), "settings.focusedRowBorder": none,
        # panel + status bar
        "panel.background": base, "panel.border": hair, "panelSection.border": hair,
        "panelTitle.activeForeground": c["text"], "panelTitle.inactiveForeground": c["overlay0"],
        "panelTitle.activeBorder": c["accent"],
        "statusBar.background": base, "statusBar.foreground": c["overlay1"], "statusBar.border": hair,
        "statusBar.focusBorder": none, "statusBar.noFolderBackground": base, "statusBar.noFolderBorder": hair,
        "statusBar.debuggingBackground": base, "statusBar.debuggingForeground": c["peach"],
        "statusBar.debuggingBorder": hair,
        "statusBarItem.hoverBackground": A("surface0", "90"), "statusBarItem.activeBackground": c["surface0"],
        "statusBarItem.remoteBackground": base, "statusBarItem.remoteForeground": c["accent"],
        "statusBarItem.prominentBackground": c["surface0"], "statusBarItem.focusBorder": none,
        "statusBarItem.errorBackground": base, "statusBarItem.errorForeground": c["red"],
        "statusBarItem.warningBackground": base, "statusBarItem.warningForeground": c["yellow"],
        # git + diff
        "gitDecoration.modifiedResourceForeground": c["yellow"], "gitDecoration.addedResourceForeground": c["green"],
        "gitDecoration.untrackedResourceForeground": c["green"], "gitDecoration.deletedResourceForeground": c["red"],
        "gitDecoration.ignoredResourceForeground": c["overlay0"], "gitDecoration.conflictingResourceForeground": c["peach"],
        "diffEditor.insertedTextBackground": A("green", "22"), "diffEditor.removedTextBackground": A("red", "22"),
        "diffEditor.insertedLineBackground": A("green", "12"), "diffEditor.removedLineBackground": A("red", "12"),
        "diffEditor.border": hair,
        # terminal
        "terminal.background": base, "terminal.foreground": c["text"], "terminal.border": hair,
        "terminalCursor.foreground": c["accent"], "terminal.selectionBackground": A("accent", "38"),
        "welcomePage.background": base, "walkThrough.embeddedEditorBackground": mantle,
    }
    names = ["Black", "Red", "Green", "Yellow", "Blue", "Magenta", "Cyan", "White"]
    ansi = t.get("ansi") or []
    if len(ansi) >= 16:
        for i, n in enumerate(names):
            col[f"terminal.ansi{n}"] = ansi[i]
            col[f"terminal.ansiBright{n}"] = ansi[i + 8]
    return col


def vscode_syntax(t, c):
    """Syntax colours from the palette roles (Catppuccin-style mapping), for themes without a
    VS Code extension of their own (the wallpaper themes run on Default Dark/Light Modern)."""
    rules = [
        (["comment", "punctuation.definition.comment"], c["overlay1"], "italic"),
        (["string", "punctuation.definition.string"], c["green"], ""),
        (["string.regexp", "constant.character.escape"], c["pink"], ""),
        (["constant.numeric", "constant.language", "constant.other", "support.constant"], c["peach"], ""),
        (["keyword", "storage", "storage.type", "storage.modifier", "keyword.control"], c["mauve"], ""),
        (["keyword.operator", "punctuation.accessor", "punctuation.separator.key-value"], c["sky"], ""),
        (["entity.name.function", "support.function", "meta.function-call entity.name.function"], c["blue"], ""),
        (["entity.name.type", "entity.name.class", "support.type", "support.class",
          "entity.other.inherited-class", "entity.name.namespace"], c["yellow"], ""),
        (["variable", "variable.other"], c["text"], ""),
        (["variable.parameter"], c["red"], "italic"),
        (["variable.language"], c["red"], "italic"),
        (["variable.other.property", "support.variable.property", "meta.object-literal.key",
          "support.type.property-name"], c["lavender"], ""),
        (["entity.name.tag"], c["blue"], ""),
        (["entity.other.attribute-name"], c["yellow"], "italic"),
        (["meta.decorator", "entity.name.function.decorator", "punctuation.decorator"], c["peach"], ""),
        (["punctuation", "meta.brace"], c["subtext0"], ""),
        (["markup.heading", "entity.name.section"], c["accent"], "bold"),
        (["markup.bold"], c["text"], "bold"), (["markup.italic"], c["text"], "italic"),
        (["markup.inline.raw", "markup.fenced_code"], c["green"], ""),
        (["markup.underline.link"], c["blue"], "underline"),
        (["markup.inserted"], c["green"], ""), (["markup.deleted"], c["red"], ""),
    ]
    tm = []
    for scopes, fg, style in rules:
        s = {"foreground": fg}
        if style:
            s["fontStyle"] = style
        tm.append({"scope": scopes, "settings": s})
    semantic = {
        "function": c["blue"], "method": c["blue"], "parameter": {"foreground": c["red"], "italic": True},
        "property": c["lavender"], "variable": c["text"], "variable.readonly": c["peach"],
        "type": c["yellow"], "class": c["yellow"], "interface": c["yellow"], "enum": c["yellow"],
        "struct": c["yellow"], "namespace": c["yellow"], "typeParameter": c["yellow"],
        "enumMember": c["teal"], "keyword": c["mauve"], "string": c["green"], "number": c["peach"],
        "comment": {"foreground": c["overlay1"], "italic": True}, "macro": c["peach"],
        "decorator": c["peach"], "selfParameter": {"foreground": c["red"], "italic": True},
    }
    return {"textMateRules": tm}, {"enabled": True, "rules": semantic}


def set_vscode_theme(settings_path, theme_name, dark, colors=None, syntax=None):
    p = Path(settings_path)
    if not p.parent.exists():
        return
    text = p.read_text() if p.exists() else "{}"
    try:
        data = json.loads(text) if text.strip() else {}
        data["workbench.colorTheme"] = theme_name
        data["window.autoDetectColorScheme"] = False
        if colors is not None:
            data["workbench.colorCustomizations"] = colors
        # palette syntax only under the themes that need it; extension themes keep their own
        scope = f"[{theme_name}]"                         # must match the theme id exactly
        tm, sem = syntax or ({}, {})
        data["editor.tokenColorCustomizations"] = {scope: tm} if syntax else {}
        data["editor.semanticTokenColorCustomizations"] = {scope: sem} if syntax else {}
        p.write_text(json.dumps(data, indent=4, ensure_ascii=False) + "\n")
    except json.JSONDecodeError:
        # settings.json with comments: patch the single key in place
        if '"workbench.colorTheme"' in text:
            text = re.sub(r'"workbench\.colorTheme"\s*:\s*"[^"]*"', f'"workbench.colorTheme": "{theme_name}"', text)
        else:
            text = text.replace("{", "{\n    \"workbench.colorTheme\": \"%s\"," % theme_name, 1)
        p.write_text(text)


BUILTIN_VSCODE = {"Default Dark Modern": "Dark Modern", "Default Light Modern": "Light Modern",
                  "Dark Modern": "Dark Modern", "Light Modern": "Light Modern"}


def t_vscode(t, c):
    v = t.get("vscode") or {}
    dark = t["variant"] == "dark"
    theme = v.get("theme") or ("Dark Modern" if dark else "Light Modern")
    # VS Code 1.10x renamed the built-ins ("Default Dark Modern" -> "Dark Modern"); old palettes
    # still carry the old id, and a token scope on the old id silently matches nothing
    theme = BUILTIN_VSCODE.get(theme, theme)
    colors = vscode_colors(t, c)
    # the built-in Modern themes get palette syntax; extension themes (Catppuccin, Nord, ...) keep theirs
    syntax = vscode_syntax(t, c) if theme in BUILTIN_VSCODE.values() else None
    for app in ("Code", "Antigravity"):
        set_vscode_theme(CONF / app / "User/settings.json", theme, dark, colors, syntax)
