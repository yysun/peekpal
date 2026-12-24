#!/bin/bash
# Assemble one portable Godot project from the viewer sources. Namespace
# resource paths so each view can keep its original shader and script names.
set -eu
dest=${1:?Pass a new destination directory named peekpal}
mkdir "$dest"
dest=$(cd "$dest" && pwd -P)
cd "$(dirname "$0")/.."
mkdir "$dest/agents"
cp .agents/skills/peekpal/agents/openai.yaml "$dest/agents/"
cp .agents/skills/peekpal/{SKILL.md,live.sh,runtime.sh} "$dest/"
godot-common/stage.sh "$dest"
cp godot-views/*.gd godot-views/main.tscn "$dest/"
sed 's/PeekPal Voyage/PeekPal/' godot-space/project.godot > "$dest/project.godot"

stage() {
  local name=$1 src=$2 file
  shift 2
  mkdir "$dest/$name"
  for file in "$@"; do
    sed -E -e "s|res://|res://$name/|g" \
      -e "s|res://$name/common/|res://common/|g" \
      -e "s@res://$name/(activity|pulse|chase|controls)\\.gd@res://common/\\1.gd@g" \
      "$src/$file.gd" > "$dest/$name/$file.gd"
  done
  for file in "$src"/*.gdshader "$src"/*.gdshaderinc; do
    if [[ -f "$file" && ! -L "$file" ]]; then cp "$file" "$dest/$name/"; fi
  done
}
stage plane godot-views/plane main earth land plane pops view
stage voyage godot-space main kit road ship
stage kart godot-kart main kart pops track
stage live-type godot main
cp godot-space/nebula*.jpg "$dest/voyage/"
mkdir -p "$dest/kart/kit/Textures"
cp godot-kart/kit/{*.glb,License.txt} "$dest/kart/kit/"
cp godot-kart/kit/Textures/*.png "$dest/kart/kit/Textures/"
