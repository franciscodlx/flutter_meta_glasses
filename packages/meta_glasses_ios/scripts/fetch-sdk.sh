#!/usr/bin/env bash
# Downloads the Meta Wearables DAT xcframeworks into ios/Frameworks.
# They are Meta's binaries (not redistributed in this package): the podspec runs this script on
# `pod install` when they are missing. Re-run with SDK_VERSION=x.y.z to change the version.
set -euo pipefail

SDK_VERSION="${SDK_VERSION:-1.1.0}"
FRAMEWORKS=(MWDATCore MWDATCamera MWDATMockDevice)
DEST="$(cd "$(dirname "$0")/.." && pwd)/ios/Frameworks"

if [ -f "$DEST/VERSION" ] && [ "$(cat "$DEST/VERSION")" = "$SDK_VERSION" ]; then
  echo "Meta Wearables DAT $SDK_VERSION already in $DEST"
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git clone --quiet --depth 1 --branch "$SDK_VERSION" --filter=blob:none --sparse \
  https://github.com/meta/meta-wearables-dat-ios.git "$TMP/sdk"
paths=()
for f in "${FRAMEWORKS[@]}"; do paths+=("/$f.xcframework"); done
git -C "$TMP/sdk" sparse-checkout set --no-cone "${paths[@]}"

rm -rf "$DEST"
mkdir -p "$DEST"
for f in "${FRAMEWORKS[@]}"; do
  cp -R "$TMP/sdk/$f.xcframework" "$DEST/"
done
echo "$SDK_VERSION" > "$DEST/VERSION"
echo "Meta Wearables DAT $SDK_VERSION -> $DEST"
