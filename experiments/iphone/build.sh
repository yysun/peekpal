#!/bin/bash
# Build the staged viewer against a locally signed Godot iPhone export.
set -eu
cd "$(dirname "$0")/.run"
app=xcode/PeekPalDemo
: "${PHONE:?Set PHONE to your device ID}" "${TEAM:?Set TEAM to your personal signing team}"
[[ $TEAM =~ ^[A-Z0-9]{10}$ ]] || exit 1
mkdir -p xcode
sed "s/TEAM_ID/$TEAM/" ../export_presets.cfg >phone/export_presets.cfg
godot --headless --path phone --export-release iOS "$PWD/$app.ipa" >pack.log 2>&1
sed -i '' 's/Apple Distribution/Apple Development/g' "$app.xcodeproj/project.pbxproj"
plutil -replace NSLocalNetworkUsageDescription -string 'Connect to your paired Mac to animate Codex activity on this Wi-Fi network.' "$app/PeekPalDemo-Info.plist"
if grep 'ERROR:' pack.log; then exit 1; fi
xcodebuild -quiet -project "$app.xcodeproj" -scheme PeekPalDemo -configuration Release \
  -destination "platform=iOS,id=$PHONE" -derivedDataPath device CODE_SIGN_IDENTITY='Apple Development' >build.log 2>&1
xcrun devicectl device install app --device "$PHONE" device/Build/Products/Release-iphoneos/PeekPalDemo.app
