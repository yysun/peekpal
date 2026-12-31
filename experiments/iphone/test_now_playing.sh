#!/bin/bash
# Run after stage.sh and keychain.sh, with the UDID of a booted disposable simulator.
set -eu
cd "$(dirname "$0")"
: "${1:?Pass a booted simulator UDID}"
mkdir -p .run/native
cp .run/phone/icon.png .run/native/NowPlaying.png
xcrun --sdk iphonesimulator clang -target "$(uname -m)-apple-ios15.0-simulator" \
  -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" -fobjc-arc -I.run test_now_playing.m \
  -framework Network -framework Foundation -framework AVFoundation -framework UIKit -framework Security -framework MediaPlayer \
  -o .run/native/test
xcrun simctl spawn "$1" "$PWD/.run/native/test" "$PWD/.run/phone/listening/"{OpenSky,Idle,Moonrise}.m4a
