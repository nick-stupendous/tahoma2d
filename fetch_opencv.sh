#!/usr/bin/env bash
set -euo pipefail

DEPS="$HOME/deps-android-arm64"
mkdir -p "$DEPS"
rm -f "$DEPS/opencv-android-sdk.zip"
rm -rf "$DEPS/OpenCV-android-sdk" "$DEPS/opencv"

OPENCV_URL="$(python3 - << 'PY'
import json, urllib.request
api_url = "https://" + "api" + "." + "github.com" + "/repos/opencv/opencv/releases/latest"
req = urllib.request.Request(api_url, headers={"User-Agent": "tahoma2d-mobile-setup"})
with urllib.request.urlopen(req) as resp:
    data = json.load(resp)
for asset in data.get("assets", []):
    name = asset.get("name", "")
    if name.endswith("-android-sdk.zip"):
        print(asset["browser_download_url"])
        break
PY
)"

test -n "$OPENCV_URL"
echo "Downloading $OPENCV_URL"
curl -fL "$OPENCV_URL" -o "$DEPS/opencv-android-sdk.zip"
unzip -q -o "$DEPS/opencv-android-sdk.zip" -d "$DEPS"
mv "$DEPS/OpenCV-android-sdk" "$DEPS/opencv"
rm -f "$DEPS/opencv-android-sdk.zip"
ls -l "$DEPS/opencv/sdk/native/jni/OpenCVConfig.cmake"
