# vscode-setup — design

**Date:** 2026-07-28
**Status:** awaiting review

## Goal

Publish Viktor's VS Code look-and-feel as a public GitHub repo that a friend or
coworker can install on Windows, macOS, or Linux — by hand, by script, or by
pointing a coding agent at it — without administrator rights.

## Non-goals

- Not a dev environment. No formatters, linters, language settings, or tool
  configuration. Those stay in Viktor's personal `settings.json`.
- Not an extension pack. Only the two extensions that affect appearance.
- No modification of VS Code program files. Nothing requiring elevation.
- Does not replace Settings Sync. Sync keeps propagating Viktor's own machines;
  this repo is the shareable artifact Sync cannot produce.

## Constraints

| Constraint | Consequence |
|---|---|
| No admin rights on the target machine | User-scope `settings.json` + marketplace extensions only |
| Must not destroy the installer's existing settings | Apply **merges** and backs up; never overwrites wholesale |
| Windows, macOS, Linux | Per-OS paths documented; keybindings use VS Code's `mac` field |
| Public repo | No secrets, ever — enforced by a scan in `export.sh` |
| Consumable by a coding agent | `CLAUDE.md` in repo root with explicit, unambiguous steps |

## Why no admin is needed

Everything lives in the user profile:

- `settings.json` — `%APPDATA%\Code\User\` (Win), `~/Library/Application Support/Code/User/` (mac), `~/.config/Code/User/` (Linux)
- extensions — `~/.vscode/extensions/`

The earlier version of this design included the APC extension, which patches
`resources/app/out/main.js` inside the VS Code installation. That required write
access to the install directory and was removed from scope entirely. Its removal
is what makes the no-admin guarantee possible.

## Repo layout

```
vscode-setup/
  README.md            human guide: screenshot, install, keybindings, customising
  CLAUDE.md            instructions for a coding agent asked to apply this
  settings/look.json   the entire look — colours, theme, icons, layout, polish
  keybindings.json     3 bindings, cross-platform
  extensions.txt       2 lines
  scripts/apply.sh     merge into settings.json (macOS/Linux/WSL), with backup
  scripts/apply.ps1    same for Windows PowerShell
  scripts/export.sh    live config -> repo, with secret scan
  docs/design.md       this file
```

## Install paths

**Not shipped: a `.code-profile` file.** The original design called for one, since
importing a profile is the friendliest path for a non-technical coworker. It is
not included because the format is produced by VS Code's own *Export Profile*
command and hand-authoring it risks shipping a file that fails to import — a bad
outcome for the path we would be recommending first. Instead the README documents
creating an empty profile and installing into it, which gets the same isolation
using only documented UI. Exporting a real `.code-profile` from a configured
machine and committing it remains a worthwhile follow-up.

**1. Script.** `apply.sh` / `apply.ps1` for people who want it in their default
profile. Backs up `settings.json` to `settings.json.bak-<timestamp>`, merges
the keys from `look.json`, writes back, then prints the two `--install-extension`
commands. Merge, not replace — an installer's unrelated settings survive.

Merge semantics, stated precisely because getting this wrong destroys data:
top-level keys from `look.json` overwrite the installer's same-named keys.
The one exception is `workbench.colorCustomizations`, which merges
**entry by entry** — an installer who has their own colour overrides keeps every
entry we do not name, rather than having the whole object replaced.

**2. Manual / agent.** `README.md` gives the per-OS path and says "paste the
contents of `settings/look.json` into your `settings.json`". `CLAUDE.md` gives an
agent the same thing as ordered steps: locate the file for the detected OS, back
it up, merge, install two extensions, tell the user to reload the window.

## Changes to the current configuration

### Delete (dead — confirmed, zero visual effect)

| Key | Why |
|---|---|
| `editorGroupHeader.tabsEmptyBackground` | Not a registered VS Code colour token; verified against 1.93.1's registry |
| `statusBar.background` | Cannot render — `workbench.statusBar.visible` is `false` |
| `statusBarItem.remoteBackground` | Same |
| `emmet.preferences` | Empty object, no effect |
| `Hack Nerd Font` in `editor.fontFamily` | Font is not installed on any of Viktor's machines; already falling back to `monospace`. Removing the name renders identically for him and stops the published repo looking different on a machine that happens to own the font. Value becomes `"monospace"`. |

### Repair (measured against the new `#1e1e2e` background)

| Key | From | To | Contrast |
|---|---|---|---|
| `focusBorder` | `#21222f` (invisible) | `#89b4fa` | 1.04 → 7.79 (needs 3.0) |
| `tab.inactiveForeground` | `#555875` | `#9399b2` | 2.37 → 5.81 (needs 4.5) |
| `button.background` | `#2344ff` | `#89b4fa` | edge vs page 2.50 → 7.79 (needs 3.0) |
| `button.foreground` | `#ffffff` | `#1e1e2e` | required by the new button colour: 7.79 |

`#89b4fa` and `#9399b2` are Catppuccin Mocha's own blue and overlay2, so the
accents now come from the theme's palette rather than from outside it.

Note: the old button's white label measured 6.28:1 and was perfectly readable.
The change is for palette coherence and for the control's edge contrast, not
because the text failed.

### Rebase the flat colour

Replace every `#21222f` with `#1e1e2e` — Catppuccin Mocha's actual base.

The four repairs above take precedence over this rebase. `focusBorder` and
`button.background` currently hold `#21222f`/`#2344ff`; they end up at `#89b4fa`,
not at `#1e1e2e`. Keys already holding other values (`input.background`
`#2e3045`, `input.border` `#3e425e`, `editorStickyScroll.border` and
`editor.lineHighlightBackground` `#2d3042`) are untouched by the rebase.

The two colours differ by a contrast ratio of 1.04, which is imperceptible, so
the look does not change. The benefit is structural: any surface not explicitly
overridden, and any new UI token a future Catppuccin or VS Code release adds,
renders at the theme base and therefore matches automatically. The setup stops
accumulating invisible seams.

`tab.activeBackground` stays `#303148` and remains distinguishable (1.30).

### Add — remove remaining chrome

| Key | Value | Effect |
|---|---|---|
| `window.commandCenter` | `false` | Removes the search pill from the title bar |
| `editor.overviewRulerLanes` | `0` | Removes the marker strip beside the scrollbar |
| `editor.overviewRulerBorder` | `false` | Removes its border |
| `editor.showFoldingControls` | `mouseover` | Fold arrows only on hover |
| `workbench.startupEditor` | `none` | No welcome tab |
| `workbench.tree.renderIndentGuides` | `none` | Calmer file tree |

### Add — polish

| Key | Value |
|---|---|
| `editor.smoothScrolling` | `true` |
| `workbench.list.smoothScrolling` | `true` |
| `terminal.integrated.smoothScrolling` | `true` |
| `editor.cursorSmoothCaretAnimation` | `on` |
| `editor.cursorBlinking` | `smooth` |
| `editor.padding.top` | `12` |

### Add — consistency

| Key | Value | Why |
|---|---|---|
| `terminal.integrated.fontSize` | `16` | Editor is 16; terminal was still at the default 14 |
| `explorer.compactFolders` | `false` | Stops single-child folders collapsing into `a/b/c` paths |
| `window.titleBarStyle` | `custom` | Set explicitly so `titleBar.*` colours apply on macOS, where a native title bar would ignore them |

### Keep deliberately (documented in README, not changed)

- `workbench.statusBar.visible: false` — hides the WSL/remote indicator too;
  accepted trade for the clean look.
- `workbench.sideBar.location: right` — this is what puts code on the left and
  stops it shifting when the sidebar toggles. The single most-questioned setting;
  README explains it.
- `editor.scrollbar.vertical/horizontal: visible` — deliberate, not an oversight.
- `editor.lineHighlightBackground: #2d3042` — measures 1.21, intentionally faint.

## Cross-platform handling

**Keybindings** get VS Code's per-platform field so `ctrl` becomes `cmd` on macOS:

```json
[
  { "key": "ctrl+n",     "mac": "cmd+n",     "command": "explorer.newFile" },
  { "key": "ctrl+n",     "mac": "cmd+n",     "command": "-workbench.action.files.newUntitledFile" },
  { "key": "ctrl+alt+n", "mac": "cmd+alt+n", "command": "explorer.newFolder" }
]
```

**Documented differences the installer should expect:**

- `monospace` resolves to Consolas on Windows and Menlo on macOS, so glyph shapes
  differ slightly between machines. Intentional — README says to set
  `editor.fontFamily` if they want a specific font.
- macOS needs `window.titleBarStyle: custom` for the title bar to take colour.
- `workbench.activityBar.location: bottom` behaves the same on all three.

## README outline

1. Screenshot
2. What this is — flat single-surface dark UI, code on the left, chrome removed
3. Requirements — VS Code 1.90+, no admin needed
4. Install — profile import (easiest) / script / manual, with the per-OS path table
5. Keybindings — the 3 bindings, **including the warning that `ctrl+n` no longer
   creates an untitled file**, which is the one surprising behaviour change
6. Customising — the one-line changes people will most want: sidebar back to the
   left, status bar back on, a different Catppuccin flavour, setting a real font
7. Reverting — restore the `.bak` file, or delete the imported profile
8. What this deliberately does not do — no formatters, no extension pack, no
   patching of VS Code

## Verification

- `look.json` parses as strict JSON.
- Every colour key in `look.json` exists in VS Code's registry (the check that
  caught `editorGroupHeader.tabsEmptyBackground`).
- Every text/background pair meets 4.5:1; every UI-component pair meets 3.0:1.
- `apply.sh` run against a settings file containing unrelated keys leaves those
  keys present and creates a `.bak`.
- `export.sh` refuses to write when given a settings file containing a
  credential-shaped key.

## Risks

- **Merge correctness.** `settings.json` is JSONC — comments and trailing commas
  are legal. The apply scripts must tolerate both when reading. Mitigated by
  backing up first so a bad merge is always recoverable.
- **Comment loss on merge.** `settings.json` may contain `//` comments. Rewriting
  it as JSON drops them. Both apply scripts detect this and say so, and the
  backup preserves the original.
- **If a `.code-profile` is added later** it becomes a second copy of the same
  configuration and can drift from `look.json`. Whoever adds it should regenerate
  it whenever `look.json` changes.
