#!/bin/bash
# (0.96.0) Sends an exported Xcode project to a Mac in the cloud to be built without signing.
#   tools/dev/mobile/ios_check.sh <exported project dir>      e.g. /home/claude/yc_test/build/ios
# Then wait a few minutes and read the result:
#   git fetch -q origin +refs/heads/ios-check-result:refs/remotes/origin/ios-check-result
#   git show origin/ios-check-result:ios-check.log
# The big Godot libraries and the game pack are left out (the cloud puts the template's back).
set -e
SRC=${1:?the exported Xcode project folder}
REPO=${REPO:-/home/claude/yugioh-crossroads}
W=$(mktemp -d)
mkdir -p "$W/project" "$W/.github/workflows"
(cd "$SRC" && tar -cf - --exclude ./Crossroads.xcframework --exclude ./MoltenVK.xcframework --exclude ./Crossroads.pck .) | tar -xf - -C "$W/project"
cp "$REPO/tools/dev/mobile/ios-check.yml" "$W/.github/workflows/ios-check.yml"
godot --version | cut -d. -f1-3 > "$W/godot_version.txt"
cd "$W"
git init -q && git checkout -q -b ios-check
git add -A && git -c user.name=crossroads -c user.email=dev@users.noreply.github.com commit -qm "iOS check $(date +%F-%H%M)"
URL=$(git -C "$REPO" remote get-url origin)
git push -qf "$URL" ios-check
echo "pushed $(du -sh "$W/project" | cut -f1) to ios-check"
rm -rf "$W"
