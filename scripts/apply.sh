#!/usr/bin/env bash
# Apply the look to VS Code on macOS, Linux, or WSL.
# Merges into your existing settings.json — your other settings are kept.
# Usage:  ./scripts/apply.sh [--dry-run] [--no-extensions] [--dir DIR]

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRY_RUN=0
NO_EXT=0
USER_DIR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)       DRY_RUN=1; shift ;;
    --no-extensions) NO_EXT=1; shift ;;
    --dir)           USER_DIR="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$USER_DIR" ]; then
  case "$(uname -s)" in
    Darwin) USER_DIR="$HOME/Library/Application Support/Code/User" ;;
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null; then
        # WSL: the interface runs on the Windows side, so that profile is the
        # one that controls how VS Code looks. Ask cmd.exe for the username, but
        # don't depend on it — it isn't always on PATH.
        CAND=""
        if command -v cmd.exe >/dev/null 2>&1; then
          WIN_USER="$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n')"
          if [ -n "$WIN_USER" ] && [ -d "/mnt/c/Users/$WIN_USER/AppData/Roaming/Code/User" ]; then
            CAND="/mnt/c/Users/$WIN_USER/AppData/Roaming/Code/User"
          fi
        fi
        if [ -z "$CAND" ]; then
          for d in /mnt/c/Users/*/AppData/Roaming/Code/User; do
            [ -f "$d/settings.json" ] && CAND="$d" && break
          done
        fi
        if [ -n "$CAND" ]; then
          USER_DIR="$CAND"
        else
          USER_DIR="$HOME/.config/Code/User"
          echo "Note: running under WSL but found no Windows VS Code profile." >&2
          echo "      Falling back to the Linux one, which will NOT change how the" >&2
          echo "      Windows interface looks. Use --dir if that isn't what you want." >&2
        fi
      else
        USER_DIR="$HOME/.config/Code/User"
      fi
      ;;
    *) echo "Unsupported OS: $(uname -s). Use --dir to point at your Code/User folder." >&2; exit 1 ;;
  esac
fi

SETTINGS="$USER_DIR/settings.json"
KEYS="$USER_DIR/keybindings.json"

echo "VS Code user folder: $USER_DIR"
if [ ! -d "$USER_DIR" ]; then
  echo "Not found. Is VS Code installed? Pass --dir to point at it manually." >&2
  exit 1
fi

command -v python3 >/dev/null 2>&1 || { echo "python3 is required." >&2; exit 1; }

STAMP="$(date +%Y%m%d-%H%M%S)"

merge() {
  local target="$1" source="$2" mode="$3"
  python3 - "$target" "$source" "$mode" "$DRY_RUN" <<'PY'
import json, os, re, shutil, sys, datetime

target, source, mode, dry = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4] == "1"

def load_jsonc(path):
    """Read JSON that may contain // comments and trailing commas."""
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        return {} if mode == "settings" else []
    raw = open(path, encoding="utf-8").read()
    out, in_str, esc, i = [], False, False, 0
    while i < len(raw):
        c = raw[i]
        if in_str:
            out.append(c)
            if esc: esc = False
            elif c == "\\": esc = True
            elif c == '"': in_str = False
            i += 1; continue
        if c == '"':
            in_str = True; out.append(c); i += 1; continue
        if c == "/" and i + 1 < len(raw) and raw[i+1] == "/":
            while i < len(raw) and raw[i] != "\n": i += 1
            continue
        if c == "/" and i + 1 < len(raw) and raw[i+1] == "*":
            i += 2
            while i + 1 < len(raw) and not (raw[i] == "*" and raw[i+1] == "/"): i += 1
            i += 2; continue
        out.append(c); i += 1
    cleaned = re.sub(r",(\s*[}\]])", r"\1", "".join(out))
    try:
        return json.loads(cleaned)
    except json.JSONDecodeError as e:
        sys.exit(f"Could not parse {path}: {e}\nFix it or move it aside, then re-run.")

new = json.load(open(source, encoding="utf-8"))
cur = load_jsonc(target)

if mode == "settings":
    had_comments = os.path.exists(target) and "//" in open(target, encoding="utf-8").read()
    added = changed = 0
    for k, v in new.items():
        if k == "workbench.colorCustomizations":
            existing = cur.get(k, {})
            if not isinstance(existing, dict): existing = {}
            for ck, cv in v.items():
                if ck not in existing: added += 1
                elif existing[ck] != cv: changed += 1
                existing[ck] = cv
            cur[k] = existing
        else:
            if k not in cur: added += 1
            elif cur[k] != v: changed += 1
            cur[k] = v
    print(f"  settings.json: {added} added, {changed} updated, {len(cur)} keys total")
    if had_comments:
        print("  note: comments in your settings.json will not survive the merge (the backup keeps them)")
else:
    kept = [k for k in cur if not any(
        k.get("command") == n.get("command") and k.get("key") == n.get("key") for n in new)]
    cur = kept + new
    print(f"  keybindings.json: {len(new)} applied, {len(kept)} of yours kept")

if dry:
    print("  (dry run — nothing written)")
    sys.exit(0)

if os.path.exists(target):
    bak = f"{target}.bak-{datetime.datetime.now():%Y%m%d-%H%M%S}"
    shutil.copy2(target, bak)
    print(f"  backup: {os.path.basename(bak)}")

with open(target, "w", encoding="utf-8") as f:
    json.dump(cur, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY
}

echo
echo "Merging settings..."
merge "$SETTINGS" "$REPO/settings/look.json" settings

echo
echo "Merging keybindings..."
merge "$KEYS" "$REPO/keybindings.json" keybindings

echo
if [ "$DRY_RUN" = "1" ]; then
  echo "Dry run complete. Re-run without --dry-run to apply."
  exit 0
fi

if [ "$NO_EXT" = "1" ]; then
  echo "Skipping extension install (--no-extensions). Needed for the theme:"
  sed 's/^/    /' "$REPO/extensions.txt"
elif command -v code >/dev/null 2>&1; then
  echo "Installing the two theme extensions..."
  while read -r ext; do
    [ -n "$ext" ] && code --install-extension "$ext" --force
  done < "$REPO/extensions.txt"
else
  echo "  'code' command not on PATH. Install these two from the Extensions view:"
  sed 's/^/    /' "$REPO/extensions.txt"
fi

echo
echo "Done. Reload VS Code:  Ctrl/Cmd+Shift+P -> 'Developer: Reload Window'"
echo "To undo: restore the .bak-* file next to your settings.json."
