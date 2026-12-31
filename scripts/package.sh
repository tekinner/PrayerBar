#!/bin/bash
# Builds build/PrayerBar.pkg, for Apple silicon and Intel. Usage: scripts/package.sh 1.2.3
set -euo pipefail
version=${1:?Usage: scripts/package.sh VERSION}
cd "$(dirname "$0")/.."
build="$PWD/build"
rm -rf "$build"
mkdir -p "$build/root"

xcodebuild -project PrayerBar.xcodeproj -scheme PrayerBar -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$build/derived" \
  MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$version" build
ditto "$build/derived/Build/Products/Release/PrayerBar.app" "$build/root/PrayerBar.app"

# Otherwise the installer may update a copy it finds elsewhere, such as a developer's own build.
pkgbuild --analyze --root "$build/root" "$build/components.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$build/components.plist"
pkgbuild --root "$build/root" --component-plist "$build/components.plist" --install-location /Applications \
  --scripts scripts/installer --identifier com.tekinner.PrayerBar.pkg --version "$version" "$build/component.pkg"

cat > "$build/requirements.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
	<key>os</key><array><string>14.0</string></array>
	<key>arch</key><array><string>arm64</string><string>x86_64</string></array>
</dict></plist>
PLIST
productbuild --synthesize --product "$build/requirements.plist" --package "$build/component.pkg" "$build/distribution.xml"
productbuild --distribution "$build/distribution.xml" --package-path "$build" "$build/PrayerBar.pkg"
echo "Built $build/PrayerBar.pkg"
