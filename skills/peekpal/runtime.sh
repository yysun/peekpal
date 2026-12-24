#!/bin/bash
# Select an official macOS Godot build. Download only if no verified copy exists.
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
verify() {
  [[ -d "$1" ]] &&
  codesign --verify --deep --strict -R='anchor apple generic and identifier "org.godotengine.godot" and certificate leaf[subject.OU] = "6K46PWY5DM"' "$1" &&
  [[ $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$1/Contents/Info.plist") == 4.8 ]] &&
  spctl --assess --type execute "$1"
}
arch=$(uname -m)
case "$arch" in
  arm64) hash=3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5 ;;
  x86_64) hash=17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8 ;;
  *) echo "Unsupported Mac architecture" >&2; exit 1 ;;
esac
cache="$HOME/Library/Caches/PeekPal/4.8-$arch"
for app in /Applications/Godot.app "$HOME/Applications/Godot.app" "$cache/Godot.app"; do
  if verify "$app"; then echo "$app"; exit 0; fi
done
mkdir -p "$cache"
stage=$(mktemp -d "$cache/setup.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
archive="Godot_v4.8-stable_macos.$arch.zip"
cd "$stage"
curl --fail --silent --show-error --location --proto '=https' --retry 2 --max-time 300 \
  "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/$archive" -o "$archive"
echo "$hash  $archive" | shasum -a 512 -c - >&2
ditto -x -k "$archive" .
verify "$stage/Godot.app" || { echo "Godot signature verification failed. Retry setup." >&2; exit 1; }
if [[ -e "$cache/Godot.app" ]]; then
  if verify "$cache/Godot.app"; then echo "$cache/Godot.app"; exit 0; fi
  mv "$cache/Godot.app" "$cache/rejected-${stage##*.}.app"
fi
mv "$stage/Godot.app" "$cache/Godot.app"
echo "$cache/Godot.app"
