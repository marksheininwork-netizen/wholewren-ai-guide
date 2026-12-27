#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
command -v xcodebuild >/dev/null || { echo "Xcode 26+ on macOS is required."; exit 1; }
command -v xcodegen >/dev/null || { echo "Install the free XcodeGen tool before building."; exit 1; }
if [[ -L Staged || ( -e Staged && ! -d Staged ) ]]; then echo "Unsafe staging directory"; exit 1; fi
rm -rf ./Staged
python3 prepare.py
xcodegen generate --spec project.yml
case "${1:-simulator}" in
  simulator)
    xcodebuild -project AIEverydayLab.xcodeproj -scheme AIEverydayLab -destination 'generic/platform=iOS Simulator' -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO build
    ;;
  archive)
    : "${APPLE_TEAM_ID:?Authorized Apple Developer team is required for a distribution archive}"
    xcodebuild -project AIEverydayLab.xcodeproj -scheme AIEverydayLab -destination 'generic/platform=iOS' -archivePath build/AIEverydayLab.xcarchive DEVELOPMENT_TEAM="$APPLE_TEAM_ID" archive
    ;;
  *) echo "Use simulator or archive."; exit 1;;
esac
