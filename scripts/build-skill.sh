#!/bin/bash
# Build the directory a GitHub skill installer copies, plus a portable ZIP.
set -euo pipefail
cd "$(dirname "$0")/.."
case "$*" in
  ""|--check) ;;
  *) echo "Usage: scripts/build-skill.sh [--check]" >&2; exit 2 ;;
esac
dest=skills/peekpal
archive=release/peekpal.zip
for path in skills release "$dest" "$archive"; do
  if [[ -L "$path" ]]; then echo "Refusing symlink: $path" >&2; exit 1; fi
done
if [[ -e "$archive" && ! -f "$archive" ]]; then
  echo "Expected an archive file at $archive" >&2
  exit 1
fi
tmp=$(mktemp -d ./.skill-build.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
godot-views/package.sh "$tmp/peekpal"
for file in SKILL.md agents/openai.yaml live.sh runtime.sh project.godot main.tscn common/local-update.md common/rates.json {plane,voyage,kart,live-type}/main.gd; do
  [[ -s "$tmp/peekpal/$file" ]] || { echo "Missing $file" >&2; exit 1; }
done
if [[ -n "$(find "$tmp/peekpal" \( -type l -o -name .godot -o -name .DS_Store -o -name node_modules -o -name '*.jsonl' \) -print)" ]]; then
  echo 'Unexpected links, caches or local files in the skill.' >&2
  exit 1
fi
check_archive() {
  unzip -q "$1" -d "$tmp/extracted"
  diff -qr "$tmp/peekpal" "$tmp/extracted/peekpal"
}
if [[ "${1:-}" == --check ]]; then
  diff -qr "$tmp/peekpal" "$dest"
  [[ -x "$dest/live.sh" && -x "$dest/runtime.sh" ]]
  if [[ -f "$archive" ]]; then check_archive "$archive"; fi
  echo "Verified $dest"
  exit
fi
(cd "$tmp" && zip -Xqr peekpal.zip peekpal)
check_archive "$tmp/peekpal.zip"
mkdir -p skills release
if [[ -e "$dest" ]] && ! diff -qr "$tmp/peekpal" "$dest" >/dev/null; then
  # Replace only a clean, previously committed release. Keep local edits.
  changes=$(git status --porcelain --ignored --untracked-files=all -- "$dest")
  if [[ -n "$changes" ]] || ! git ls-files --error-unmatch -- "$dest/SKILL.md" >/dev/null 2>&1; then
    echo "Local changes in $dest. Preserve them before rebuilding." >&2
    exit 1
  fi
  mv "$dest" "$tmp/previous"
fi
if [[ ! -e "$dest" ]]; then
  if ! mv "$tmp/peekpal" "$dest"; then
    if [[ -d "$tmp/previous" ]]; then mv "$tmp/previous" "$dest"; fi
    exit 1
  fi
fi
mv "$tmp/peekpal.zip" "$archive"
echo "Built $dest and $archive"
