#!/bin/bash
# (0.96.0) Makes exporting the Android APK possible where Google's servers cannot be reached.
# Godot only wants the Android SDK to sign the APK: this gives it a stand-in SDK whose apksigner is
# tools/dev/android/apksigner.py (APK Signature Scheme v2, in Python) and points the editor at it.
#   tools/dev/android/setup.sh            once per machine (or per new session)
# The signing key is NOT in the repo. It lives in $KEYS (default /home/claude/keys): crossroads.keystore
# and crossroads.pass. Keep a copy: an APK signed with another key cannot be installed over this one.
# With no key there, one is made (only the very first time ever: after that, bring back the copy).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
SHIM=${SHIM:-/opt/android-sdk-shim}
KEYS=${KEYS:-/home/claude/keys}
python3 -c "import cryptography" 2>/dev/null || pip install --break-system-packages -q cryptography
mkdir -p "$SHIM/platform-tools" "$SHIM/build-tools/35.0.1" "$KEYS"
printf '#!/bin/sh\necho "adb stand-in: there is no device here" >&2\nexit 1\n' > "$SHIM/platform-tools/adb"
printf '#!/bin/sh\nexec python3 "%s/apksigner.py" "$@"\n' "$HERE" > "$SHIM/build-tools/35.0.1/apksigner"
chmod +x "$SHIM/platform-tools/adb" "$SHIM/build-tools/35.0.1/apksigner"
ES=$(ls ~/.config/godot/editor_settings-4.*.tres 2>/dev/null | head -1)
if [ -n "$ES" ]; then
  sed -i '/^export\/android\/android_sdk_path/d' "$ES"
  sed -i "/^\[resource\]/a export/android/android_sdk_path = \"$SHIM\"" "$ES"
fi
if [ ! -f "$KEYS/crossroads.keystore" ]; then
  echo "No signing key in $KEYS: making a new one (keep a copy of it!)"
  python3 -c "import secrets; print(secrets.token_urlsafe(18))" > "$KEYS/crossroads.pass"
  keytool -genkeypair -keystore "$KEYS/crossroads.keystore" -storetype PKCS12 -alias crossroads -keyalg RSA \
    -keysize 4096 -validity 10000 -storepass "$(cat "$KEYS/crossroads.pass")" \
    -dname "CN=Crossroads, O=Atlas Peak Games" 2>&1 | grep -v JAVA_TOOL_OPTIONS
fi
echo "Android export ready: SDK stand-in at $SHIM, key at $KEYS/crossroads.keystore"
