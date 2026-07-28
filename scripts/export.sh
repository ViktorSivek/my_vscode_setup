#!/usr/bin/env bash
# Pull the live VS Code config back into settings/look.json.
#
# Only the keys look.json already manages are exported, so personal settings
# (formatters, database clients, tokens, project paths) can never leak into a
# public repo. Anything credential-shaped aborts the export.
#
# Usage:  ./scripts/export.sh [--dir /path/to/Code/User]

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
USER_DIR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dir)     USER_DIR="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$USER_DIR" ]; then
  case "$(uname -s)" in
    Darwin) USER_DIR="$HOME/Library/Application Support/Code/User" ;;
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null && command -v cmd.exe >/dev/null 2>&1; then
        WIN_USER="$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n')"
        CAND="/mnt/c/Users/$WIN_USER/AppData/Roaming/Code/User"
        [ -d "$CAND" ] && USER_DIR="$CAND" || USER_DIR="$HOME/.config/Code/User"
      else
        USER_DIR="$HOME/.config/Code/User"
      fi
      ;;
    *) echo "Unsupported OS. Use --dir." >&2; exit 1 ;;
  esac
fi

echo "Reading: $USER_DIR/settings.json"
command -v python3 >/dev/null 2>&1 || { echo "python3 is required." >&2; exit 1; }

python3 - "$USER_DIR/settings.json" "$REPO/settings/look.json" <<'PY'
import json, os, re, sys

live_path, look_path = sys.argv[1], sys.argv[2]

def load_jsonc(path):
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
        if c == '"': in_str = True; out.append(c); i += 1; continue
        if c == "/" and i+1 < len(raw) and raw[i+1] == "/":
            while i < len(raw) and raw[i] != "\n": i += 1
            continue
        out.append(c); i += 1
    return json.loads(re.sub(r",(\s*[}\]])", r"\1", "".join(out)))

live = load_jsonc(live_path)
look = json.load(open(look_path, encoding="utf-8"))

DANGER = re.compile(
    r"token|secret|password|passwd|api[_-]?key|credential|bearer|"
    r"private[_-]?key|connectionstring|\bpat\b|proxy",
    re.I)

# 1. Refuse if a managed key's name or value looks credential-shaped.
problems = []
for k in look:
    if k not in live: continue
    blob = json.dumps({k: live[k]})
    if DANGER.search(blob):
        problems.append(k)
if problems:
    sys.exit("ABORTED - these keys look credential-shaped:\n  " + "\n  ".join(problems))

# 2. Export only keys look.json already manages.
out, missing, changed = {}, [], []
for k, old in look.items():
    if k not in live:
        missing.append(k); out[k] = old; continue
    if k == "workbench.colorCustomizations":
        merged = {ck: live[k].get(ck, cv) for ck, cv in old.items()}
        gone = [ck for ck in old if ck not in live[k]]
        if gone: missing.append(f"{k} -> {', '.join(gone)}")
        if merged != old: changed.append(k)
        out[k] = merged
    else:
        out[k] = live[k]
        if live[k] != old: changed.append(k)

with open(look_path, "w", encoding="utf-8") as f:
    json.dump(out, f, indent=2, ensure_ascii=False)
    f.write("\n")

print(f"  exported {len(out)} managed keys")
print(f"  changed:  {', '.join(changed) if changed else '(none)'}")
if missing:
    print("  not present in live config, kept from repo:")
    for m in missing: print(f"    {m}")
print("\nReview with 'git diff' before committing.")
PY
