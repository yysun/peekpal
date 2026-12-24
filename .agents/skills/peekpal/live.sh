#!/bin/bash
# Launch one independent viewer per physical workspace and session home.
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
viewer=$(cd "$(dirname "$0")" && pwd -P)
case "${1:-}" in
  plan|plane) view=plane ;;
  voyage|kart) view=$1 ;;
  live-type|living-type|live_type|"living type"|"live type") view=live-type ;;
  "") view="" ;;
  *) echo 'Choose plane, voyage, kart or live-type.' >&2; exit 2 ;;
esac
project=$(pwd -P)
home=$(cd "${CODEX_HOME:-$HOME/.codex}" && pwd -P) || { echo "Cannot open the Codex home." >&2; exit 1; }
key=$(printf '%s\0%s' "$project" "$home" | shasum -a 256 | cut -d' ' -f1)
dir="$HOME/Library/Caches/PeekPal/windows/$key"
mkdir -p "$dir"
log="$dir/peekpal.log"
request="$dir/view.request"
report() {
  state=$(awk '/^(watching|mixed|unavailable) / {s=$0} END {print s}' "$log")
  case "$state" in
    watching*) echo "PeekPal watching $project · ${state#* } eligible sessions · $(awk '/^view / {v=$2} END {print v}' "$log")"; exit 0 ;;
    mixed*) echo "Paused. Multiple Codex accounts in this project." >&2; exit 1 ;;
    unavailable*) echo "Cannot read Codex sessions. Check access to the sessions directory and retry." >&2; exit 1 ;;
  esac
}
if [[ -f "$log" ]]; then
  pid=$(awk '/^viewer [0-9]+$/ {print $2; exit}' "$log")
  if [[ -n "$pid" && $(ps -ww -p "$pid" -o command=) == *"--log-file $log "* ]]; then
    osascript -l JavaScript -e "ObjC.import('AppKit'); $.NSRunningApplication.runningApplicationWithProcessIdentifier($pid).activateWithOptions(2)" >/dev/null
    if [[ -n "$view" ]]; then
      printf '%s\n' "$view" > "$dir/request.$$"
      mv "$dir/request.$$" "$request"
      for ((i=0; i<100; i++)); do
        if [[ ! -e "$request" ]]; then break; fi
        sleep 0.1
      done
      if [[ -e "$request" ]]; then echo 'View change not confirmed.' >&2; exit 1; fi
    fi
    report
    echo "PeekPal is still starting. Retry shortly." >&2
    exit 1
  fi
fi
app=$(/bin/bash "$viewer/runtime.sh") || { echo "Could not verify or acquire Godot 4.8. Check connectivity and retry." >&2; exit 1; }
# Stage from the checkout only for a local skill. A distributed skill already
# includes its resources. Import models and textures in a writable cache.
tmp=$(mktemp -d "$dir/build.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
if [[ -f "$viewer/project.godot" ]]; then
  cp -R "$viewer" "$tmp/project"
else
  /bin/bash "$viewer/../../../godot-views/package.sh" "$tmp/project"
fi
fingerprint=$(cd "$tmp/project" && find . -type f -exec shasum -a 256 {} + | LC_ALL=C sort | shasum -a 256 | cut -d' ' -f1)
built="$dir/$fingerprint"
if [[ ! -d "$built" ]]; then
  "$app/Contents/MacOS/Godot" --headless --path "$tmp/project" --import > "$dir/import.log" 2>&1
  if grep -q 'ERROR:' "$dir/import.log"; then echo "Godot import failed. See $dir/import.log" >&2; exit 1; fi
  mv "$tmp/project" "$built"
fi
: > "$log"
if [[ -f "$request" ]]; then mv "$request" "$tmp/old-request"; fi
open -n "$app" --args --path "$built" --resolution 1280x720 --log-file "$log" -- --project="$project" --codex-home="$home" --view="${view:-plane}" --request="$request"
for ((i=0; i<150; i++)); do
  sleep 0.2
  report
done
echo "PeekPal did not confirm the project within 30 seconds. Check macOS permissions and retry." >&2
exit 1
