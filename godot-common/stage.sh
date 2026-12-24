#!/bin/bash
# Materialize the common resources under a viewer's Godot resource root.
set -eu
dest=${1:?Pass the destination Godot project directory}/common
mkdir -p "$dest"
src=$(cd "$(dirname "$0")" && pwd -P)
cp "$src"/*.gd "$src"/*.gdshader "$dest/"
cp "$src/../src/rates.json" "$dest/"
cp "$src/../prompts/local-update.md" "$dest/"
