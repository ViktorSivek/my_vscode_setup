# Instructions for a coding agent

If someone asked you to "set up VS Code like this repo", follow these steps
exactly. They are ordered, and step 3 is the one that destroys data if you skip
it.

## What this repo is

A VS Code **appearance** configuration: colours, theme, icon theme, layout, and
the two Catppuccin extensions. It is not a dev environment and contains no
language, formatter, or linter settings.

## Steps

**1. Detect the OS and locate the VS Code user folder.**

| OS | Folder |
|---|---|
| Windows | `%APPDATA%\Code\User\` |
| macOS | `~/Library/Application Support/Code/User/` |
| Linux | `~/.config/Code/User/` |

If you are in **WSL**, use the *Windows* path — VS Code's interface runs on the
Windows side, so a Linux-side `settings.json` will have no effect on how it
looks. Find the Windows username with `cmd.exe /c 'echo %USERNAME%'` and use
`/mnt/c/Users/<user>/AppData/Roaming/Code/User/`.

If the folder does not exist, stop and tell the user VS Code doesn't appear to be
installed. Do not create it.

**2. Prefer the existing script over doing it yourself.**

```bash
./scripts/apply.sh --dry-run   # then without --dry-run
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply.ps1
```

The scripts already handle OS detection, backup, merging, and extension install.
Only hand-roll the merge if the script fails, and say why it failed.

**3. If you do it by hand: MERGE, never overwrite.**

The user almost certainly has their own settings in `settings.json`. Replacing
the file destroys their configuration.

- Copy `settings.json` to `settings.json.bak-<timestamp>` **before** writing.
- Read their file as **JSONC** — it may legally contain `//` comments and
  trailing commas. A strict JSON parser will fail on a perfectly valid file.
- Apply top-level keys from `settings/look.json` over theirs.
- For `workbench.colorCustomizations`, merge **entry by entry**. Do not replace
  the whole object — they may have their own colour overrides to keep.
- Tell the user if their file had comments, since a JSON rewrite drops them.

**4. Keybindings.**

Merge `keybindings.json` the same way. The entries already carry a `mac` field,
so do **not** rewrite `ctrl` to `cmd` yourself — VS Code resolves that.

**5. Extensions.**

```bash
code --install-extension catppuccin.catppuccin-vsc --force
code --install-extension catppuccin.catppuccin-vsc-icons --force
```

If `code` is not on PATH, tell the user to install both from the Extensions view
rather than guessing at the extensions directory.

**6. Finish.**

Tell the user to run **Developer: Reload Window**, and mention two things:

- `Ctrl/Cmd+N` now creates a file in the explorer instead of an untitled editor.
  This surprises everyone; say it up front.
- Their backup is at `settings.json.bak-<timestamp>` if they want to undo.

## Do not

- **Do not** require or request administrator/sudo rights. Nothing here needs
  them. If something seems to, you have the wrong path.
- **Do not** modify anything inside the VS Code installation directory
  (`resources/app/**`). No file there needs to change. An earlier version of this
  setup did patch `main.js`; it was removed deliberately.
- **Do not** install any extension not listed in `extensions.txt`.
- **Do not** copy across formatter, linter, or language settings. They are
  intentionally absent.
- **Do not** set `update.mode` to `none`. Earlier versions did this to protect a
  patched install; it silently blocks security updates and is no longer needed.

## If asked to change the look

Edit `settings/look.json`, then keep contrast valid: text at 4.5:1 minimum,
UI controls at 3:1. `docs/design.md` records the measured values. The background
`#1e1e2e` is Catppuccin Mocha's own base — keep it that way so unlisted surfaces
blend in automatically.
