#!/usr/bin/env bash
# Builds the single-file HTML guide from the template and a content file.
#
# Usage: build-html.sh <content.html> <diagram folder> <base> <head> <out.html>
#
# In the content file, a line that holds only one of these is replaced:
#   <!-- diagram: <name> | <description> -->  <diagram folder>/<name>.mmd as an image
#   <!-- diff: <path> -->                     the diff of that file
# The title comes from the first <h1>. Run it in the repository.
set -euo pipefail

[ "$#" -eq 5 ] || { echo "usage: build-html.sh <content.html> <diagram folder> <base> <head> <out.html>" >&2; exit 2; }
content=$1 diagrams=$2 base=$3 head=$4 out=$5
here=$(cd "$(dirname "$0")" && pwd)
template="$here/../assets/guide-template.html"
max_lines=400
[ -f "$content" ] || { echo "missing file: $content" >&2; exit 2; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
live=0
bash "$here/changed-files.sh" "$base" "$head" > "$tmp/files"

escape() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'; }

diagram() {
  local name=$1 text=$2 src="$diagrams/$1.mmd" code=0 log width
  [ -f "$src" ] || { echo "missing diagram: $src" >&2; exit 1; }
  if [ "$live" -eq 0 ]; then
    log=$(bash "$here/diagrams.sh" "$src" "$tmp/svg" 2>&1) || code=$?
    if [ "$code" -eq 1 ]; then echo "$log" >&2; exit 1; fi
    if [ "$code" -ne 0 ]; then live=1; echo "note: diagrams are not embedded, the page needs internet to draw them" >&2; fi
  fi
  text=$(printf '%s' "$text" | escape)
  if [ "$live" -eq 1 ]; then
    printf '<figure class="diagram"><pre class="mermaid">'
    escape < "$src"
    printf '</pre><figcaption>%s</figcaption></figure>\n' "$text"
  else
    # The first viewBox is the diagram; later ones are arrow heads.
    width=$(grep -o 'viewBox="[^"]*"' "$tmp/svg/$name.svg" | awk 'NR == 1 { print int($3) }')
    printf '<figure class="diagram"><img alt="%s" width="%s" src="data:image/svg+xml;base64,' "$text" "${width:-800}"
    base64 < "$tmp/svg/$name.svg" | tr -d '\n'
    printf '"><figcaption>%s</figcaption></figure>\n' "$text"
  fi
}

diff_block() {
  local path=$1 old total
  # Git shows a rename as a new file unless it also gets the old path.
  old=$(awk -F '\t' -v p="$path" '$5 == p { print $6 }' "$tmp/files")
  git diff -M "$base...$head" -- "$path" ${old:+"$old"} > "$tmp/diff"
  [ -s "$tmp/diff" ] || { echo "no diff for: $path" >&2; exit 1; }
  total=$(wc -l < "$tmp/diff" | tr -d ' ')
  printf '<details class="diff"><summary>Show diff</summary><pre>'
  sed -n "/^@@/,\$p" "$tmp/diff" | sed -n "1,${max_lines}p" | escape | awk '
    /^@@/ { c = "hunk" } /^\+/ { c = "add" } /^-/ { c = "del" } /^[ \\]/ { c = "ctx" }
    { printf "<span class=\"%s\">%s\n</span>", c, $0 }'
  printf '</pre>'
  if [ "$total" -gt "$max_lines" ]; then printf '<p class="cut">The first %s lines. See the full diff on GitHub or with git.</p>' "$max_lines"; fi
  printf '</details>\n'
}

while IFS= read -r line || [ -n "$line" ]; do
  trimmed=$(printf '%s' "$line" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  case "$trimmed" in
    '<!-- diagram: '*' -->')
      arg=${trimmed#'<!-- diagram: '}; arg=${arg%' -->'}
      diagram "${arg%% | *}" "${arg#* | }" ;;
    '<!-- diff: '*' -->')
      arg=${trimmed#'<!-- diff: '}
      diff_block "${arg%' -->'}" ;;
    *) printf '%s\n' "$line" ;;
  esac
done < "$content" > "$tmp/content"

title=$(tr '\n' ' ' < "$content" | sed -n 's/.*<h1[^>]*>\(.*\)<\/h1>.*/\1/p' | sed 's/<[^>]*>//g')
id=$(git rev-parse --short "$head")

while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    '<!-- TITLE -->') printf '<title>%s</title>\n' "${title:-Review guide}" ;;
    '<!-- CONTENT -->') printf '<main data-guide="%s">\n' "$id"; cat "$tmp/content"; echo '</main>' ;;
    '<!-- MERMAID -->')
      if [ "$live" -eq 1 ]; then
        echo '<script type="module">import m from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs"; m.initialize({ startOnLoad: false }); document.querySelectorAll("details").forEach(d => { if (d.querySelector(".mermaid")) { d.dataset.shut = d.open ? "" : "1"; d.open = true; } }); await m.run(); document.querySelectorAll("details[data-shut=\"1\"]").forEach(d => { d.open = false; });</script>'
      fi ;;
    *) printf '%s\n' "$line" ;;
  esac
done < "$template" > "$tmp/page"
cp "$tmp/page" "$out"
echo "$out"
