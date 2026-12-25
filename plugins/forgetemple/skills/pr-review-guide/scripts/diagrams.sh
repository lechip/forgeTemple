#!/usr/bin/env bash
# Checks and renders Mermaid diagrams with mermaid-cli.
#
# Usage: diagrams.sh <guide.md | diagram.mmd> <output folder>
# A .md file: checks each mermaid block. A .mmd file: writes <name>.svg.
# Exit 0: valid. Exit 1: a diagram has an error (the message says which).
# Exit 3: mermaid-cli cannot run here. Check the diagrams by hand.
set -euo pipefail

[ "$#" -eq 2 ] || { echo "usage: diagrams.sh <guide.md | diagram.mmd> <output folder>" >&2; exit 2; }
in=$1
dir=$2
[ -f "$in" ] || { echo "missing file: $in" >&2; exit 2; }
mkdir -p "$dir"

if command -v mmdc >/dev/null 2>&1; then cli=(mmdc)
elif command -v npx >/dev/null 2>&1; then cli=(npx -y @mermaid-js/mermaid-cli@11)
else echo "UNAVAILABLE: no mmdc and no npx"; exit 3; fi

name=$(basename "$in")
case "$name" in
  *.md) out="$dir/checked-$name" ;;
  *) out="$dir/${name%.*}.svg" ;;
esac

args=(-i "$in" -o "$out" -q)
# Chrome does not start as root (containers, CI) with its sandbox on.
if [ "$(id -u)" -eq 0 ]; then
  echo '{"args":["--no-sandbox"]}' > "$dir/puppeteer.json"
  args+=(-p "$dir/puppeteer.json")
fi

if log=$("${cli[@]}" "${args[@]}" 2>&1); then
  echo "OK: $in"
elif printf '%s' "$log" | grep -qiE 'parse error|lexical error|syntax error|UnknownDiagram|No diagram type'; then
  echo "INVALID: $in"
  printf '%s\n' "$log" | head -n 15
  exit 1
else
  echo "UNAVAILABLE: mermaid-cli did not run"
  printf '%s\n' "$log" | head -n 5
  exit 3
fi
