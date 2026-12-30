#!/bin/bash
# Run from .run before export. Godot loads the host build while exporting
# and links the device build into the signed iOS app.
set -eu
godot --headless --dump-gdextension-interface >/dev/null
xcrun --sdk iphoneos clang -target arm64-apple-ios15.0 -isysroot "$(xcrun --sdk iphoneos --show-sdk-path)" \
  -DPEEKPAL_WATCH -fobjc-arc -Os -I. -c ../relay_keychain.m -o relay_keychain.o
xcrun libtool -static -o phone/librelay.a relay_keychain.o
xcrun clang -fobjc-arc -Os -I. -dynamiclib ../relay_keychain.m -framework Foundation -framework Security -o phone/librelay.dylib
cat >phone/relay.gdextension <<'EXT'
[configuration]
entry_symbol = "peekpal_keychain_init"
compatibility_minimum = "4.8"

[libraries]
ios.arm64 = "res://librelay.a"
macos = "res://librelay.dylib"
EXT
godot --headless --path phone --import >keychain-import.log 2>&1
if grep 'ERROR:' keychain-import.log; then exit 1; fi
