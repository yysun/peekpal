#!/bin/bash
# Make disposable Godot projects from the same committed Plane sources.
set -eu
cd "$(dirname "$0")"
umask 077
mkdir -p .run
for role in mac phone; do
  dir=".run/$role"
  if [[ -d $dir ]]; then mv "$dir" "$(mktemp -d /private/tmp/peekpal-stage.XXXXXX)/$role"; fi
  mkdir "$dir"
  if [[ $role = mac ]]; then
    cp -R ../../skills/peekpal/. "$dir/"
  else
    cp -R ../../skills/peekpal/{common,plane,plane_view.gd,project.godot,main.tscn} "$dir/"
    cp -R fonts "$dir/"
    cp phone.gd "$dir/"
    sed -i '' "s|common/host.gd|$role.gd|" "$dir/main.tscn"
    # Playback with mixing leaves other apps playing and follows iOS media volume.
    cat >>"$dir/project.godot" <<'EOF'
[audio]
general/ios/session_category=3
general/ios/mix_with_others=true
EOF
    # Leave UI resolution and terrain intact. Reduce the phone's 3D fill cost.
    sed -i '' 's|anti_aliasing/quality/msaa_3d=2|anti_aliasing/quality/msaa_3d=1|' "$dir/project.godot"
    cp ../../docs/plane.jpg splash.png "$dir/"
    # The launch screen and Godot's own splash both show this. 4 is Cover. Godot reads only PNG this early.
    sed -i '' '/^\[application\]/a\
config/icon="res://plane.jpg"\
boot_splash/image="res://splash.png"\
boot_splash/stretch_mode=4\
boot_splash/bg_color=Color(0.35, 0.6, 0.87, 1)
' "$dir/project.godot"
    sed -i '' '/^\[rendering\]/a\
scaling_3d/scale=0.85\
textures/vram_compression/import_etc2_astc=true\
renderer/rendering_method="mobile"
' "$dir/project.godot"
  fi
  godot --headless --path "$dir" --import >".run/$role-import.log" 2>&1
  if grep "ERROR:" ".run/$role-import.log"; then exit 1; fi
done
