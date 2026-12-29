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
    cp -R ../../app/. "$dir/"
  else
    cp -R ../../app/{common,plane,plane_view.gd,project.godot,main.tscn} "$dir/"
    cp -R fonts "$dir/"
    cp phone.gd "$dir/"
    # AVAudioPlayer cannot read the Ogg assets used by Godot.
    mkdir "$dir/listening"
    for pair in OpenSky:music Message:message Commit:commit; do
      ffmpeg -nostdin -loglevel error -i "$dir/plane/${pair%:*}.ogg" -c:a aac -b:a 160k "$dir/listening/${pair#*:}.m4a"
    done
    sed -i '' "s|common/host.gd|$role.gd|" "$dir/main.tscn"
    # Expand from the short edge in either grip. SCREEN_SENSOR allows iOS rotation.
    sed -i '' 's|viewport_width=1920|viewport_width=1200|
/^\[display\]/a\
window/handheld/orientation=6
' "$dir/project.godot"
    # Playback with mixing leaves other apps playing and follows iOS media volume.
    cat >>"$dir/project.godot" <<'EOF'
[audio]
general/ios/session_category=3
general/ios/mix_with_others=true
EOF
    # Leave UI resolution and terrain intact. Reduce the phone's 3D fill cost.
    sed -i '' 's|anti_aliasing/quality/msaa_3d=2|anti_aliasing/quality/msaa_3d=1|' "$dir/project.godot"
    # Keep the opaque icon and the splash that desktop uses too. It fills either orientation.
    sed -i '' '/^config\/icon\.macos=/d' "$dir/project.godot"
    cp ../../app/{icon,splash}.png "$dir/"
    sed -i '' '/^\[rendering\]/a\
scaling_3d/scale=0.85\
textures/vram_compression/import_etc2_astc=true\
renderer/rendering_method="mobile"
' "$dir/project.godot"
  fi
  godot --headless --path "$dir" --import >".run/$role-import.log" 2>&1
  if grep "ERROR:" ".run/$role-import.log"; then exit 1; fi
done
