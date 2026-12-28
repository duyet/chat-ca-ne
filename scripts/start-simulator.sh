#!/bin/bash
# Unpacks the built app and starts the simulator named in DEVICE, or a new
# iPhone SE for "small". CALM=true turns Reduce Motion on.
set -euo pipefail
mkdir -p build/screenshots build/video build/dd
tar -xzf products.tgz -C build/dd
rm products.tgz
# The machine does not have the iOS of this Xcode, and an older one cannot fold.
xcodebuild -downloadPlatform iOS -quiet | tail -1
export SIM_MAX=$(xcrun --sdk iphonesimulator --show-sdk-version)
list() { xcrun simctl list devices available -j; }
if [ "$DEVICE" = small ]; then
  large=$(list | python3 scripts/pick-simulator.py "iPhone 18 Pro")
  runtime=$(list | python3 -c 'import json,sys; print(next(r for r,ds in json.load(sys.stdin)["devices"].items() if any(d["udid"]==sys.argv[1] for d in ds)))' "$large")
  device=$(xcrun simctl create small com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation "$runtime")
else
  device=$(list | python3 scripts/pick-simulator.py "$DEVICE")
fi
echo "SIM=$device" >> "$GITHUB_ENV"
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
if [ "${CALM:-}" = true ]; then
  xcrun simctl spawn "$device" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
fi
scripts/settle.sh
