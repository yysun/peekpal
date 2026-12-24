#!/bin/bash
# Assemble the portable Godot project and compile each view in an isolated copy.
set -euo pipefail
cd "$(dirname "$0")/.."
case "$*" in
  ""|--check) ;;
  *) echo "Usage: scripts/build-skill.sh [--check]" >&2; exit 2 ;;
esac
dest=skills/peekpal
for path in skills "$dest"; do
  if [[ -L "$path" ]]; then echo "Refusing symlink: $path" >&2; exit 1; fi
done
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
# Godot writes imported assets and UIDs beside the sources. Keep those out of Git.
engine=$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)
if [[ ! -x "$engine" || "$("$engine" --version)" != 4.8.* ]]; then
  echo 'Install Godot 4.8 to build the skill.' >&2
  exit 1
fi
root=$(cd "$tmp" && pwd -P)
cp -R "$root/peekpal" "$root/app"
mkdir -p "$root/workspace" "$root/home/sessions"
run_godot() {
  if ! "$engine" --headless --path "$root/app" "$@" > "$root/build.log" 2>&1 ||
      grep -q 'ERROR:' "$root/build.log"; then
    cat "$root/build.log" >&2
    exit 1
  fi
}
run_godot --import
for view in plane voyage kart live-type; do
  run_godot --quit-after 5 -- --project="$root/workspace" --codex-home="$root/home" --view="$view" --ollama=off
  grep -Fxq "view $view" "$root/build.log" || { cat "$root/build.log" >&2; exit 1; }
  echo "Verified $view"
done
if [[ "${1:-}" == --check ]]; then
  diff -qr "$tmp/peekpal" "$dest"
  [[ -x "$dest/live.sh" && -x "$dest/runtime.sh" ]]
  echo "Verified $dest"
  exit
fi
mkdir -p skills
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
echo "Built $dest"
