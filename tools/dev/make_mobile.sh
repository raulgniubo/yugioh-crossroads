#!/bin/bash
# (0.96.0) The phone and tablet builds, from the same commit as the computer builds.
#
#   tools/dev/make_mobile.sh <out dir>
#
# Makes, in <out dir>:
#   Crossroads-<V>-android.apk     Android (64-bit ARM), signed with the game's key, installs over
#                                  any earlier one; holds the small game pack (like the Windows update)
#   Crossroads-<V>-ios-xcode.zip   the Xcode project for iPhone and iPad: open it on a Mac, pick your
#                                  team under Signing, press Run with the device plugged in
# Both need base.pck (Base N, the same file the computer uses) inside the device's Crossroads Data
# folder, with the cards and your models: copied once.
#
# Needs: tools/dev/android/setup.sh run once (stand-in SDK and the signing key in $KEYS), the engine
# libraries for Android and iOS in bin/ (.github/workflows/mobile-native.yml), the export templates.
# PROJECT is the copy the export runs in (import cache in place), REPO the git checkout.
set -e
OUT=${1:?where to put the files}
PROJECT=${PROJECT:-/home/claude/yc_test}
REPO=${REPO:-/home/claude/yugioh-crossroads}
KEYS=${KEYS:-/home/claude/keys}
export HOME=${GODOT_HOME:-/root}
[ -f "$KEYS/crossroads.keystore" ] || { echo "no signing key in $KEYS: run tools/dev/android/setup.sh (and bring back the saved key)"; exit 1; }
[ -x /opt/android-sdk-shim/build-tools/35.0.1/apksigner ] || "$REPO/tools/dev/android/setup.sh"
cd "$PROJECT"
V=$(grep -m1 '^config/version=' project.godot | cut -d'"' -f2)
# Android wants a number that grows with every version: 0.96.0 -> 9600.
CODE=$(echo "$V" | awk -F. '{print $1*100000 + $2*100 + $3}')
sed -i "s/^version\/code=.*/version\/code=$CODE/" export_presets.cfg
mkdir -p "$OUT" build/android build/ios
rm -rf build/android/* build/ios/*

echo "== Android $V (code $CODE)"
GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYS/crossroads.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=crossroads \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$KEYS/crossroads.pass")" \
CR_PACK=main godot --headless --export-release "Android" build/android/Crossroads.apk > /tmp/rel_android.log 2>&1 || { tail -20 /tmp/rel_android.log; exit 1; }
python3 "$REPO/tools/dev/android/apksigner.py" verify build/android/Crossroads.apk 2>&1 | sed -n 1,2p
unzip -l build/android/Crossroads.apk | grep -q "lib/arm64-v8a/libocgbridge.android.arm64.so" && echo "duel engine inside: ok"
cp build/android/Crossroads.apk "$OUT/Crossroads-$V-android.apk"

echo "== iOS $V"
CR_PACK=main godot --headless --export-release "iOS" build/ios/Crossroads.zip > /tmp/rel_ios.log 2>&1 || { tail -20 /tmp/rel_ios.log; exit 1; }
ls build/ios/Crossroads/dylibs/bin/ocgbridge.ios.xcframework > /dev/null && echo "duel engine inside: ok"
# (0.97.6) Nearby Duel: iOS asks before the game may talk to other phones on the local network.
python3 - <<'PYEOF'
import plistlib
p = "build/ios/Crossroads/Crossroads-Info.plist"
d = plistlib.load(open(p, "rb"))
d["NSLocalNetworkUsageDescription"] = "Nearby Duel: to find and duel a friend's phone on the same Wi-Fi or hotspot."
plistlib.dump(d, open(p, "wb"))
print("Info.plist: local network reason added")
PYEOF
rm -f "$OUT/Crossroads-$V-ios-xcode.zip"
(cd build/ios && zip -q -r -9 "$OUT/Crossroads-$V-ios-xcode.zip" . -x "Crossroads.zip")
echo "== done"
ls -la "$OUT" | awk 'NR>1 && $9 ~ /android|ios/ {printf "%8.1f MB  %s\n", $5/1e6, $9}'
