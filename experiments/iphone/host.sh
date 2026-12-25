#!/bin/bash
# The ticket stays in a private directory outside both exported Godot projects.
set -eu
umask 077
project=$(cd "${1:?workspace required}" && pwd -P)
cd "$(dirname "$0")/.run"
export CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
exec godot --headless --path mac -- "${2:-$(ipconfig getifaddr en0)}" "$PWD/ticket.json" "$project"
