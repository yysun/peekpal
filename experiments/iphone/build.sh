#!/bin/bash
# Build the staged viewer against a locally signed Godot iPhone export.
set -eu
cd "$(dirname "$0")/.run"
app=xcode/PeekPalDemo
: "${PHONE:?Set PHONE to your device ID}" "${TEAM:?Set TEAM to your personal signing team}"
[[ $TEAM =~ ^[A-Z0-9]{10}$ ]] || exit 1
mkdir -p xcode
bash ../keychain.sh
sed "s/TEAM_ID/$TEAM/" ../export_presets.cfg >phone/export_presets.cfg
godot --headless --path phone --export-release iOS "$PWD/$app.ipa" >pack.log 2>&1
sed -i '' 's/Apple Distribution/Apple Development/g' "$app.xcodeproj/project.pbxproj"
plutil -replace NSLocalNetworkUsageDescription -string 'Find PeekPal computers and show your paired computer’s activity on this Wi-Fi network.' "$app/PeekPalDemo-Info.plist"
plutil -replace NSBonjourServices -json '["_peekpal._tcp"]' "$app/PeekPalDemo-Info.plist"
plutil -replace UIBackgroundModes -json '["audio"]' "$app/PeekPalDemo-Info.plist"
plutil -replace CFBundleVersion -string '1.0.3' "$app/PeekPalDemo-Info.plist"
plutil -replace NSSupportsLiveActivities -bool YES "$app/PeekPalDemo-Info.plist"
ruby ../watch/embed.rb
# The OS can thin the launcher icon. Give MediaPlayer its own named image.
cover="$app/Images.xcassets/NowPlaying.imageset"
mkdir -p "$cover"
cp phone/icon.png "$cover/NowPlaying.png"
echo '{"images":[{"filename":"NowPlaying.png","idiom":"universal","scale":"1x"}],"info":{"version":1,"author":"xcode"}}' >"$cover/Contents.json"
if grep 'ERROR:' pack.log; then exit 1; fi
# iOS keeps a launch image by its name, even after an update. A new picture needs a new name.
splash="Splash$(shasum phone/splash.png | cut -c1-8)"
rm -rf "$app/Images.xcassets/"Splash????????.imageset
mv "$app/Images.xcassets/SplashImage.imageset" "$app/Images.xcassets/$splash.imageset"
sed -i '' "s/\"SplashImage\"/\"$splash\"/g" "$app/Launch Screen.storyboard"
xcodebuild -quiet -project "$app.xcodeproj" -scheme PeekPalDemo -configuration Release \
  -destination "platform=iOS,id=$PHONE" -derivedDataPath device CODE_SIGN_IDENTITY='Apple Development' >build.log 2>&1
signed=device/Build/Products/Release-iphoneos/PeekPalDemo.app
codesign --verify --strict "$signed"
test "$(plutil -extract CFBundleIdentifier raw -o - "$signed/Info.plist")" = com.yysun.peekpal.demo
test "$(plutil -extract UIBackgroundModes.0 raw -o - "$signed/Info.plist")" = audio
test "$(security cms -D -i "$signed/embedded.mobileprovision" | plutil -extract Entitlements.application-identifier raw -o - -)" = "$TEAM.com.yysun.peekpal.demo"
xcrun devicectl device install app --device "$PHONE" "$signed"
