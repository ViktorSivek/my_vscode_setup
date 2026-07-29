# my_vscode_setup

A flat, quiet dark theme for VS Code. One background colour everywhere, no seams
between panels, most of the chrome removed, code on the left.

Built on [Catppuccin Mocha](https://github.com/catppuccin/vscode) — this repo is
the layer on top: 58 colour overrides that flatten every surface, plus the layout
and polish settings that go with it.

![The setup, showing this repo's own look.json](docs/screenshot.png)

**No administrator rights needed.** Everything here is user-scope configuration
and two marketplace extensions. Nothing patches VS Code itself.

---

## What you get

- **One surface.** VS Code draws borders between the editor, sidebar, tabs, panel
  and title bar by default. All of them are set to the same colour, so the window
  reads as a single field instead of a grid of boxes.
- **Code on the left.** The sidebar sits on the right, so toggling it doesn't
  shove your code sideways — the thing that quietly annoys everyone who leaves it
  on the left.
- **Chrome removed.** No status bar, minimap, breadcrumbs, command centre,
  overview ruler, layout controls or welcome tab.
- **Bigger and airier.** 16px, 25px line height, 12px of padding above the first
  line, and a terminal that matches the editor.
- **Smooth everything.** Cursor, editor, lists and terminal all scroll and blink
  smoothly rather than snapping.

## Requirements

- VS Code 1.90 or newer
- Nothing else. No admin, no fonts to install, no build step.

---

## Install

### Option 1 — Script

Merges into your current settings and installs the two extensions.

```bash
git clone https://github.com/ViktorSivek/my_vscode_setup.git
cd my_vscode_setup
./scripts/apply.sh --dry-run   # see what would change
./scripts/apply.sh             # apply it
```

Useful flags: `--no-extensions` if you already have the Catppuccin extensions,
and `--dir` to point at a VS Code profile folder explicitly.

> **On WSL:** the script targets your *Windows* VS Code profile, because that's
> what controls the interface. If it can't find one it says so rather than
> silently writing to the Linux profile, which would appear to do nothing.

On Windows:

```powershell
git clone https://github.com/ViktorSivek/my_vscode_setup.git
cd my_vscode_setup
powershell -ExecutionPolicy Bypass -File .\scripts\apply.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\apply.ps1
```

The script **merges** — your unrelated settings stay. It backs up
`settings.json` to `settings.json.bak-<timestamp>` first, so undo is always a
file copy away.

### Option 2 — By hand

1. Install the two extensions from `extensions.txt`
2. Open your `settings.json` (`Ctrl/Cmd+Shift+P` → *Preferences: Open User
   Settings (JSON)*)
3. Paste the contents of [`settings/look.json`](settings/look.json) into it
4. Same for [`keybindings.json`](keybindings.json) → *Preferences: Open Keyboard
   Shortcuts (JSON)*
5. Reload the window

Where that file lives, if you'd rather edit it directly:

| OS | Path |
|---|---|
| Windows | `%APPDATA%\Code\User\settings.json` |
| macOS | `~/Library/Application Support/Code/User/settings.json` |
| Linux | `~/.config/Code/User/settings.json` |

> **Using WSL?** VS Code's interface runs on the Windows side, so use the Windows
> path even when your code lives in Linux. `apply.sh` detects this and picks the
> right one.

After either method: **Ctrl/Cmd+Shift+P → Developer: Reload Window**.

### Want to try it without touching your own setup?

Create an empty VS Code **profile** first, then install into that:

1. Gear icon → **Profiles → New Profile…**, name it whatever, create and switch
   to it
2. Run the install in that profile
3. Switch back to **Default** from the same menu whenever you like

Profiles keep settings, keybindings and extensions separate, so your own
configuration is never touched and there's nothing to undo.

---

## Keybindings

Three bindings. Two of them change something you already use, so read this bit.

| Keys | Does |
|---|---|
| `Ctrl+N` / `Cmd+N` | New **file** in the explorer |
| `Ctrl+Alt+N` / `Cmd+Alt+N` | New **folder** in the explorer |

> ### ⚠️ `Ctrl+N` no longer opens an untitled file
>
> This is the one thing that will feel like a bug. By default `Ctrl+N` opens a
> blank untitled editor; here it creates a real file in the explorer instead.
>
> If you want the old behaviour back, delete the entry containing
> `"-workbench.action.files.newUntitledFile"` from your `keybindings.json` — that
> line is what removes the default binding.
>
> Either way, **File → New Text File** still opens an untitled editor.

Everything else is stock VS Code. This repo doesn't ship a keymap.

---

## What's in `settings/look.json`

Grouped in the order they appear in the file:

| Group | What it covers |
|---|---|
| Theme | Catppuccin Mocha + its icon theme |
| Typography | 16px font, 25px line height, matching terminal size |
| `colorCustomizations` | 58 entries — the flattening. This is the bulk of the file. |
| Layout | Sidebar right, activity bar bottom, compact tabs, custom title bar |
| Chrome removal | Status bar, minimap, breadcrumbs, command centre, overview ruler, indent guides, welcome tab |
| Scrollbars | Always visible, 10px |
| Polish | Smooth scrolling and cursor, editor top padding |
| File tree | No compact folders, file nesting on |

### About the background colour

Every flattened surface uses `#1e1e2e`, which is **Catppuccin Mocha's own
background**. That's deliberate: any surface not listed here, and any new one a
future VS Code or Catppuccin release introduces, falls back to exactly the same
colour and blends in on its own. Nothing to maintain.

### Contrast

Text and UI colours were checked against WCAG. Inactive tab labels are
`#9399b2` (5.81:1), the focus ring is `#89b4fa` (7.79:1), and buttons pair
`#89b4fa` with dark text (7.79:1). If you fork this and change colours, keep
text at 4.5:1 and controls at 3:1 or the setup stops being usable for anyone
navigating by keyboard.

---

## Customising

The changes people ask for most, all one line in your `settings.json`:

```jsonc
// sidebar back on the left
"workbench.sideBar.location": "left",

// bring the status bar back (shows git branch, errors, WSL indicator)
"workbench.statusBar.visible": true,

// activity bar back to the side
"workbench.activityBar.location": "default",

// a different Catppuccin flavour
"workbench.colorTheme": "Catppuccin Frappe",   // or Macchiato, or Latte for light

// use a real font instead of the system default
"editor.fontFamily": "JetBrainsMono Nerd Font, monospace",
```

> **On fonts:** `editor.fontFamily` is deliberately left as `monospace`, so you
> get your system's default — Consolas on Windows, Menlo on macOS. That means the
> theme looks very slightly different per machine. Set it explicitly above if you
> want it identical everywhere.

**Changing a Catppuccin flavour?** The 58 colour overrides are pinned to Mocha's
palette, so switching to Latte (light) will look wrong until you change
`#1e1e2e` to that flavour's base too.

---

## Reverting

- **Installed into a separate profile:** gear → Profiles → delete the profile.
  Nothing else to do.
- **Script or manual install:** the script left a backup next to your
  `settings.json` (path in the table above). Restore it:
  ```bash
  cd ~/.config/Code/User          # or the path for your OS
  ls settings.json.bak-*          # find the newest one
  mv settings.json.bak-20260729-101500 settings.json
  ```
- Then uninstall the two Catppuccin extensions if you want them gone.

---

## What this deliberately isn't

- **Not an extension pack.** Two extensions, both themes. No language support,
  no linters, no formatters.
- **Not a dev environment.** No `formatOnSave`, no Prettier, no Python or Go
  settings. Those are personal and stay out of here.
- **Not patching VS Code.** An earlier version of this setup used an extension
  that rewrites VS Code's own program files to get rounded tab corners. It broke
  on every update, needed write access to the install directory, and turned out
  not even to be working. It's gone. That's why this needs no admin rights.

---

## Repo layout

```
settings/look.json    the whole look
keybindings.json      3 bindings, cross-platform
extensions.txt        2 extensions
scripts/apply.sh      merge into settings.json (macOS/Linux/WSL)
scripts/apply.ps1     the same for Windows
scripts/export.sh     push local changes back into this repo
CLAUDE.md             instructions for a coding agent asked to install this
docs/design.md        why each decision was made, with the contrast measurements
```

## License

MIT — see [LICENSE](LICENSE). Take it, fork it, change the colours.
