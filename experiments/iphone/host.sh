#!/bin/bash
# Publish only the local endpoint. Keep the approval inbox private to the Mac user.
set -eu
umask 077
project=$(cd "${1:?workspace required}" && pwd -P)
cd "$(dirname "$0")/.run"
export CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
ip=${2:-$(ipconfig getifaddr en0)}
godot --headless --path mac -- "$ip" "$PWD/approval" "$project" &
host=$!
cleanup() {
  kill "$host" 2>/dev/null || :
  if [[ -n ${ad:-} ]]; then kill "$ad" 2>/dev/null || :; fi
}
trap cleanup EXIT
trap 'exit 0' INT TERM HUP
if [[ $ip != 127.0.0.1 ]]; then
  /usr/bin/dns-sd -P PeekPal _peekpal._tcp local 47631 peekpal-plane.local "$ip" &
  ad=$!
fi
wait "$host"
