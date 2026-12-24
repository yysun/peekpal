#!/bin/bash
# Launch one independent viewer per physical workspace and session home.
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
viewer=$(cd "$(dirname "$0")" && pwd -P)
ollama=off
choice=""
for option in "$@"; do
  if [[ "$option" == --ollama ]]; then ollama=on
  elif [[ -z "$choice" ]]; then choice=$option
  else echo 'Choose one view and optional --ollama.' >&2; exit 2
  fi
done
case "$choice" in
  plan|plane) view=plane ;;
  voyage|kart) view=$choice ;;
  live-type|living-type|live_type|"living type"|"live type") view=live-type ;;
  "") view="" ;;
  *) echo 'Choose plane, voyage, kart or live-type.' >&2; exit 2 ;;
esac
project=$(pwd -P)
physical() { (cd "$1" 2>/dev/null && pwd -P) || echo "$1"; }
home=$(physical "${CODEX_HOME:-$HOME/.codex}")
claude=$(physical "${CLAUDE_CONFIG_DIR:-$HOME/.claude}")
if [[ ! -d "$home" && ! -d "$claude" ]]; then echo "Found neither Codex nor Claude Code data." >&2; exit 1; fi
key=$( { printf '%s\0%s' "$project" "$home"; if [[ -n "${CLAUDE_CONFIG_DIR:-}" ]]; then printf '\0%s' "$claude"; fi; } | shasum -a 256 | cut -d' ' -f1)
dir="$HOME/Library/Caches/PeekPal/windows/$key"
mkdir -p "$dir"
log="$dir/peekpal.log"
request="$dir/view.request"
report() {
  state=$(awk '/^(watching|mixed|unavailable) / {s=$0} END {print s}' "$log")
  case "$state" in
    watching*|mixed\ [1-9]*)
      mode=$(awk '/^narrator / {m=$2} END {print m}' "$log")
      if [[ "$mode" == checking ]]; then return 0; fi
      if [[ "$state" == mixed* ]]; then echo "Codex is paused: two accounts changed chats here in the last day. Claude Code continues."; fi
      if [[ "$ollama" == on && "${mode:-off}" == off ]]; then
        echo "Direct progress active. Check Ollama and select a local model beside the view picker." >&2
      fi
      echo "PeekPal watching $project · ${state#* } eligible sessions · $(awk '/^view / {v=$2} END {print v}' "$log") · Ollama ${mode:-off}"; exit 0 ;;
    mixed*) echo "Paused. Chats from two Codex accounts changed in this project in the last day. Archive the other account's chats, or wait a day." >&2; exit 1 ;;
    unavailable*) echo "Cannot read the Codex or Claude Code sessions. Check access to their folders and retry." >&2; exit 1 ;;
  esac
}
# One launch at a time. The first import takes a while, and a second request must find its
# window, not open another. The system releases the lock when this script ends, however it ends.
exec 9> "$dir/launch.lock"
if ! /usr/bin/perl -e '$SIG{ALRM} = sub { exit 1 }; alarm 60; open(LOCK, ">&=9") && flock(LOCK, 2) or exit 1'; then
  echo "PeekPal is still starting. Retry shortly." >&2
  exit 1
fi
if [[ -f "$log" ]]; then
  pid=$(awk '/^viewer [0-9]+$/ {print $2; exit}' "$log")
  if [[ -n "$pid" && $(ps -ww -p "$pid" -o command=) == *"--log-file $log "* ]]; then
    osascript -l JavaScript -e "ObjC.import('AppKit'); $.NSRunningApplication.runningApplicationWithProcessIdentifier($pid).activateWithOptions(2)" >/dev/null 2>&1 || true # A window that stays behind can still change its view.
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
messages=auto # Your messages show in Living Type only. 1 shows them and tool labels in every view, 0 in none. This counts for a window that this launch opens.
case "${PEEKPAL_SHOW_MESSAGES:-}" in 1) messages=on ;; 0) messages=off ;; esac
history_home=${PEEKPAL_HOME:-$HOME/.peekpal}
if [[ "$history_home" != /* ]]; then history_home="$project/$history_home"; fi
app=$(/bin/bash "$viewer/runtime.sh") || { echo "Could not verify or acquire Godot 4.8. Check connectivity and retry." >&2; exit 1; }
# Import models and textures in a writable cache. Never change the skill folder.
tmp=$(mktemp -d "$dir/build.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
cp -R "$viewer" "$tmp/project"
fingerprint=$(cd "$tmp/project" && find . -type f -exec shasum -a 256 {} + | LC_ALL=C sort | shasum -a 256 | cut -d' ' -f1)
built="$dir/$fingerprint"
if [[ ! -d "$built" ]]; then
  imported=yes
  "$app/Contents/MacOS/Godot" --headless --path "$tmp/project" --import > "$dir/import.log" 2>&1 || imported=no
  if [[ $imported == no ]] || grep -q 'ERROR:' "$dir/import.log"; then echo "Godot import failed. See $dir/import.log" >&2; exit 1; fi
  mv "$tmp/project" "$built"
fi
: > "$log"
if [[ -f "$request" ]]; then mv "$request" "$tmp/old-request"; fi
open -n "$app" --args --path "$built" --log-file "$log" -- --project="$project" --codex-home="$home" --claude-home="$claude" --view="$view" --request="$request" --ollama="$ollama" --history-home="$history_home" --messages="$messages"
for ((i=0; i<150; i++)); do
  sleep 0.2
  report
done
echo "PeekPal did not confirm the project within 30 seconds. Check macOS permissions and retry." >&2
exit 1
