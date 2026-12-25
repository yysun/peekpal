#!/bin/bash
# Developer entry point for the same viewer and private trial preferences as Finder.
set -eu
project=$(cd "${1:?workspace required}" && pwd -P)
cd "$(dirname "$0")"
umask 077
mkdir -p .run/preferences
exec godot --path "$PWD/.run/mac" -- --project="$project" --history-home="$PWD/.run/preferences"
