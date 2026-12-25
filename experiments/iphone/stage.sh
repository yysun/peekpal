#!/bin/bash
# Make disposable Godot projects from the same committed Plane sources.
set -eu
cd "$(dirname "$0")"
umask 077
mkdir -p .run
for role in mac phone; do
  dir=".run/$role"
  mkdir -p "$dir"
  cp -R ../../skills/peekpal/{common,plane,plane_view.gd,project.godot,main.tscn} "$dir/"
  cp link.gd "$role.gd" "$dir/"
  if [[ $role = mac ]]; then cp project_events.gd test_projection.gd "$dir/"; fi
  sed -i '' "s|common/host.gd|$role.gd|" "$dir/main.tscn"
  if [[ $role = phone ]]; then
    cp ../../docs/plane.jpg "$dir/"
    sed -i '' '/^\[application\]/a\
config/icon="res://plane.jpg"
' "$dir/project.godot"
    sed -i '' '/^\[rendering\]/a\
textures/vram_compression/import_etc2_astc=true\
renderer/rendering_method="mobile"
' "$dir/project.godot"
  fi
  godot --headless --path "$dir" --import >".run/$role-import.log" 2>&1
done
