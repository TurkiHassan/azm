#!/bin/zsh
# Regenerate, build for the simulator and install. usage: Design/tools/build.sh
set -e
cd "$(dirname "$0")/../.."
SIM=${SIM:-B99669B3-48C1-4141-8316-28FEAF5EB2A5}
xcodegen generate --quiet
xcodebuild -project Azm.xcodeproj -scheme Azm -destination "id=$SIM" -configuration Debug \
  -derivedDataPath ~/Library/Caches/AzmBuild -clonedSourcePackagesDirPath ~/Library/Caches/StudioBuild/spm build 2>&1 \
  | grep -E "error:|BUILD (SUCCEEDED|FAILED)" | sed "s|$PWD/||" | sort -u | head -40
xcrun simctl install $SIM ~/Library/Caches/AzmBuild/Build/Products/Debug-iphonesimulator/Azm.app
