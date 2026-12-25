#!/usr/bin/env bash
# Builds a PR body from two parts that have different owners:
#   - the text around the guide block: a person, or a factory decision file
#   - the guide block, between two marker lines: the pr-review-guide skill
# Each part can change while the other stays as it is. No model merges text.
#
# Usage: pr-body.sh --body <current body> --out <file>
#                   [--guide <guide.md> --head <commit>]  new guide block
#                   [--top <file>]                        new text above the block
#
# With --guide, a ticked file stays ticked if its content is the same in the
# commit of the old guide and in <commit>. Run it in the repository.
# Exit 3: the result is longer than GitHub accepts.
set -euo pipefail

limit=65536
body="" guide="" head="" top="" out=""
while [ "$#" -gt 0 ]; do
  [ "$#" -ge 2 ] || { echo "missing value for $1" >&2; exit 2; }
  case "$1" in
    --body) body=$2 ;;
    --guide) guide=$2 ;;
    --head) head=$2 ;;
    --top) top=$2 ;;
    --out) out=$2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift 2
done
[ -n "$body" ] && [ -n "$out" ] || { echo "--body and --out are necessary" >&2; exit 2; }
[ -z "$guide" ] || [ -n "$head" ] || { echo "--guide needs --head" >&2; exit 2; }
for f in "$body" ${guide:+"$guide"} ${top:+"$top"}; do
  [ -f "$f" ] || { echo "missing file: $f" >&2; exit 2; }
done

start_re='^<!-- pr-review-guide:start head=[0-9a-f]* -->$'
end_re='^<!-- pr-review-guide:end -->$'

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# GitHub returns CRLF after an edit in the browser.
tr -d '\r' < "$body" > "$tmp/body"

starts=$(grep -c "$start_re" "$tmp/body" || true)
ends=$(grep -c "$end_re" "$tmp/body" || true)
if [ "$starts" -gt 1 ] || [ "$starts" != "$ends" ]; then
  echo "the guide markers in the current body are damaged ($starts start, $ends end); nothing written" >&2
  exit 1
fi

: > "$tmp/above"; : > "$tmp/block"; : > "$tmp/below"
if [ "$starts" -eq 1 ]; then
  s=$(grep -n "$start_re" "$tmp/body" | cut -d: -f1)
  e=$(grep -n "$end_re" "$tmp/body" | cut -d: -f1)
  [ "$s" -lt "$e" ] || { echo "the guide markers are in the wrong order; nothing written" >&2; exit 1; }
  awk -v s="$s" -v e="$e" -v d="$tmp" '
    NR < s { print > (d "/above") }
    NR >= s && NR <= e { print > (d "/block") }
    NR > e { print > (d "/below") }' "$tmp/body"
else
  cp "$tmp/body" "$tmp/above"
fi

if [ -n "$top" ]; then tr -d '\r' < "$top" > "$tmp/above"; fi

if [ -n "$guide" ]; then
  tr -d '\r' < "$guide" > "$tmp/guide"
  if grep -q -e "$start_re" -e "$end_re" "$tmp/guide"; then
    echo "the guide must not contain the marker lines; this script adds them" >&2
    exit 1
  fi
  head=$(git rev-parse --verify "$head^{commit}")

  # Paths where each old entry is ticked.
  : > "$tmp/keep"
  old=$(sed -n '1s/.*head=\([0-9a-f]*\) .*/\1/p' "$tmp/block")
  if [ -n "$old" ] && git cat-file -e "$old^{commit}" 2>/dev/null; then
    awk '/^[ \t]*- \[[ xX]\][^`]*`[^`]*`/ {
           split($0, p, "`")
           if ($0 ~ /^[ \t]*- \[[xX]\]/) yes[p[2]] = 1; else no[p[2]] = 1
         }
         END { for (f in yes) if (!(f in no)) print f }' "$tmp/block" > "$tmp/ticked"
    while IFS= read -r f; do
      # A glob entry has no single content to compare, so it starts again.
      case "$f" in *'*'*) continue ;; esac
      a=$(git rev-parse --verify --quiet "$old:$f" || echo none)
      b=$(git rev-parse --verify --quiet "$head:$f" || echo none)
      if [ "$a" = "$b" ]; then printf '%s\n' "$f" >> "$tmp/keep"; fi
    done < "$tmp/ticked"
  fi

  {
    echo "<!-- pr-review-guide:start head=$head -->"
    awk -v keep="$tmp/keep" '
      BEGIN { while ((getline f < keep) > 0) k[f] = 1 }
      /^[ \t]*- \[ \][^`]*`[^`]*`/ { split($0, p, "`"); if (p[2] in k) sub(/\[ \]/, "[x]") }
      { print }' "$tmp/guide"
    echo "<!-- pr-review-guide:end -->"
  } > "$tmp/block"
fi

# Join the parts that have text, with one empty line between them.
trim() { awk 'NF { for (; n > 0; n--) if (seen) print ""; n = 0; seen = 1; print; next } { n++ }' "$1"; }
: > "$tmp/out"
for part in above block below; do
  trim "$tmp/$part" > "$tmp/part"
  [ -s "$tmp/part" ] || continue
  if [ -s "$tmp/out" ]; then echo >> "$tmp/out"; fi
  cat "$tmp/part" >> "$tmp/out"
done

size=$(wc -m < "$tmp/out" | tr -d ' ')
if [ "$size" -gt "$limit" ]; then
  echo "the body has $size characters; GitHub accepts $limit. Shorten the collapsed sections of the guide." >&2
  exit 3
fi
cp "$tmp/out" "$out"
if [ -n "$guide" ]; then echo "kept $(wc -l < "$tmp/keep" | tr -d ' ') ticked files"; fi
echo "$out"
