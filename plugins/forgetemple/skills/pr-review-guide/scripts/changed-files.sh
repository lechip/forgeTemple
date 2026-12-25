#!/usr/bin/env bash
# Lists every changed file of a diff, or checks that a guide covers them all.
#
# Usage: changed-files.sh <base> <head>
#          One tab-separated line per file:
#          status  added  deleted  anchor  path  [old path of a rename or copy]
#          The diff link of a file is <PR_URL>/files#diff-<anchor>.
#        changed-files.sh <base> <head> --check <guide.md | page.html>
#          Exit 0 when the tour and the diff name the same files, else 1.
#          A tour entry can be a glob, such as `locales/*.json`.
set -euo pipefail

if [ "$#" -ne 2 ] && ! { [ "$#" -eq 4 ] && [ "$3" = "--check" ]; }; then
  echo "usage: changed-files.sh <base> <head> [--check <guide>]" >&2
  exit 2
fi
range="$1...$2"

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum
  elif command -v shasum >/dev/null 2>&1; then shasum -a 256
  else openssl dgst -sha256 -r; fi | cut -d' ' -f1
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git diff -M --name-status -z "$range" -- > "$tmp/status"
git diff -M --numstat -z "$range" -- > "$tmp/num"

# Both lists come out of git in the same order, so they are read side by side.
list() {
  local status old path counts added deleted
  while IFS= read -r -d '' status <&3; do
    old=""
    IFS= read -r -d '' path <&3
    IFS= read -r -d '' counts <&4
    case "$status" in
      R*|C*)
        old=$path
        IFS= read -r -d '' path <&3
        IFS= read -r -d '' _ <&4
        IFS= read -r -d '' _ <&4
        ;;
    esac
    added=${counts%%$'\t'*}
    deleted=${counts#*$'\t'}
    deleted=${deleted%%$'\t'*}
    printf '%s\t%s\t%s\t%s\t%s' "$status" "$added" "$deleted" "$(printf '%s' "$path" | sha256)" "$path"
    if [ -n "$old" ]; then printf '\t%s' "$old"; fi
    printf '\n'
  done 3< "$tmp/status" 4< "$tmp/num"
}

if [ "$#" -eq 2 ]; then
  list
  exit 0
fi

guide=$4
[ -f "$guide" ] || { echo "missing file: $guide" >&2; exit 2; }
list | cut -f5 > "$tmp/changed"
{
  sed -n 's/^[[:space:]]*- \[[ xX]\][^`]*`\([^`]*\)`.*/\1/p' "$guide"
  grep -o 'data-file="[^"]*"' "$guide" | sed 's/^data-file="//; s/"$//; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' || true
} > "$tmp/listed"

bad=0
while IFS= read -r path; do
  found=0
  while IFS= read -r entry; do
    if [ "$entry" = "$path" ]; then found=1; break; fi
    case "$entry" in
      # Unquoted on purpose: the entry is a glob.
      # shellcheck disable=SC2254
      *'*'*) case "$path" in $entry) found=1; break ;; esac ;;
    esac
  done < "$tmp/listed"
  if [ "$found" -eq 0 ]; then echo "MISSING from the tour: $path"; bad=1; fi
done < "$tmp/changed"

while IFS= read -r entry; do
  found=0
  while IFS= read -r path; do
    if [ "$entry" = "$path" ]; then found=1; break; fi
    case "$entry" in
      # shellcheck disable=SC2254
      *'*'*) case "$path" in $entry) found=1; break ;; esac ;;
    esac
  done < "$tmp/changed"
  if [ "$found" -eq 0 ]; then echo "NOT in the diff: $entry"; bad=1; fi
done < "$tmp/listed"

if [ "$bad" -eq 0 ]; then echo "OK: $(wc -l < "$tmp/changed" | tr -d ' ') changed files, all in the tour"; fi
exit "$bad"
