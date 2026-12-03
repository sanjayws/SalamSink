#!/bin/bash
# Builds the Salam Audio Router installer (2-channel driver) from the repo root.
#
# Signed customer build (Ordinexis Developer ID):
#   SIGN=true \
#   APP_IDENTITY="Developer ID Application: Ordinexis Sdn Bhd (TEAMID)" \
#   INSTALLER_IDENTITY="Developer ID Installer: Ordinexis Sdn Bhd (TEAMID)" \
#   DEV_TEAM_ID=TEAMID \
#   NOTARIZE=true NOTARIZE_PROFILE="notarytool keychain profile"      # local Mac
#   # or, in CI: NOTARY_APPLE_ID=... NOTARY_PASSWORD=... (app-specific password)
#   bash Installer/create_installer.sh
#
# Unsigned test build (never give it to customers):  SIGN=false bash Installer/create_installer.sh
set -eu

driverName="SalamAudioRouter"
displayName="Salam Audio Router"
channels=2

sign="${SIGN:-}"
notarize="${NOTARIZE:-$sign}"
case "$sign" in true|false) ;; *) echo "Set SIGN=true (Ordinexis Developer ID) or SIGN=false (unsigned test build)."; exit 1;; esac
case "$notarize" in true|false) ;; *) echo "NOTARIZE must be true or false."; exit 1;; esac
if [ "$sign" = false ] && [ "$notarize" = true ]; then echo "An unsigned build cannot be notarised (SIGN=false NOTARIZE=true)."; exit 1; fi
if [ "$sign" = true ]; then
  : "${APP_IDENTITY:?Set APP_IDENTITY (Developer ID Application: Ordinexis Sdn Bhd (TEAMID))}"
  : "${INSTALLER_IDENTITY:?Set INSTALLER_IDENTITY (Developer ID Installer: Ordinexis Sdn Bhd (TEAMID))}"
fi
if [ "$notarize" = true ]; then
  if [ -n "${NOTARY_APPLE_ID:-}" ]; then
    : "${NOTARY_PASSWORD:?Set NOTARY_PASSWORD (app-specific password) with NOTARY_APPLE_ID}"
    : "${DEV_TEAM_ID:?Set DEV_TEAM_ID with NOTARY_APPLE_ID}"
  else
    : "${NOTARIZE_PROFILE:?Set NOTARIZE_PROFILE (notarytool keychain profile) or NOTARY_APPLE_ID + NOTARY_PASSWORD}"
  fi
fi

if [ ! -d SalamAudioRouter.xcodeproj ]; then
  echo "Run this script from the repository root:  bash Installer/create_installer.sh"; exit 1
fi
version="$(cat VERSION)"
[ -n "$version" ] || { echo "VERSION file is missing or empty."; exit 1; }

ch="${channels}ch"
variant="$driverName$ch"
bundleID="com.ordinexis.$variant"
work="Installer/work"
rm -rf build "$work"
mkdir -p "$work/root" "$work/resources"

# Build (Xcode signing off: the bundle is signed explicitly below with the Ordinexis identity).
xcodebuild \
  -project SalamAudioRouter.xcodeproj \
  -configuration Release \
  -target SalamAudioRouter CONFIGURATION_BUILD_DIR=build \
  CODE_SIGNING_ALLOWED=NO \
  MARKETING_VERSION="$version" \
  PRODUCT_BUNDLE_IDENTIFIER="$bundleID" \
  GCC_PREPROCESSOR_DEFINITIONS='$GCC_PREPROCESSOR_DEFINITIONS kNumber_Of_Channels='"$channels"' kPlugIn_BundleID=\"'"$bundleID"'\" kDriver_Name=\"'"$driverName"'\"'

# A fresh plug-in factory UUID per build, replacing the repository default in both places.
uuid="$(uuidgen)"
plist="build/SalamAudioRouter.driver/Contents/Info.plist"
sed "s/f399a931-811d-4804-b601-eb8a2cbf2514/$uuid/g" "$plist" > "$work/Info.plist"
mv "$work/Info.plist" "$plist"
mv build/SalamAudioRouter.driver "$work/root/$variant.driver"
rm -rf build

if [ "$sign" = true ]; then
  codesign --force --deep --options runtime --timestamp --sign "$APP_IDENTITY" "$work/root/$variant.driver"
else
  codesign --force --deep --sign - "$work/root/$variant.driver"   # ad-hoc: Apple Silicon requires a signature
fi

chmod 755 Installer/scripts/preinstall Installer/scripts/postinstall
componentPkg="$work/$variant-component.pkg"
if [ "$sign" = true ]; then
  pkgbuild --sign "$INSTALLER_IDENTITY" --root "$work/root" --scripts Installer/scripts \
    --identifier "$bundleID" --version "$version" --install-location /Library/Audio/Plug-Ins/HAL "$componentPkg"
else
  pkgbuild --root "$work/root" --scripts Installer/scripts \
    --identifier "$bundleID" --version "$version" --install-location /Library/Audio/Plug-Ins/HAL "$componentPkg"
fi

cp Installer/welcome.html Installer/conclusion.html "$work/resources/"
cp LICENSE "$work/resources/LICENSE.txt"
cat > "$work/distribution.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
    <title>$displayName by Ordinexis $version</title>
    <welcome file="welcome.html"/>
    <license file="LICENSE.txt"/>
    <conclusion file="conclusion.html"/>
    <domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
    <options customize="never" require-scripts="false" hostArchitectures="x86_64,arm64"/>
    <volume-check>
        <allowed-os-versions>
            <os-version min="12.0"/>
        </allowed-os-versions>
    </volume-check>
    <choices-outline>
        <line choice="$bundleID"/>
    </choices-outline>
    <choice id="$bundleID" visible="true" title="$displayName" start_selected="true">
        <pkg-ref id="$bundleID"/>
    </choice>
    <pkg-ref id="$bundleID" version="$version" onConclusion="RequireRestart">$variant-component.pkg</pkg-ref>
</installer-gui-script>
XML

if [ "$sign" = true ]; then
  out="Installer/$variant-$version.pkg"
  productbuild --sign "$INSTALLER_IDENTITY" --distribution "$work/distribution.xml" \
    --resources "$work/resources" --package-path "$work" "$out"
else
  out="Installer/$variant-$version-UNSIGNED-TEST.pkg"
  productbuild --distribution "$work/distribution.xml" \
    --resources "$work/resources" --package-path "$work" "$out"
fi

if [ "$notarize" = true ]; then
  if [ -n "${NOTARY_APPLE_ID:-}" ]; then
    xcrun notarytool submit "$out" --wait --team-id "$DEV_TEAM_ID" --apple-id "$NOTARY_APPLE_ID" --password "$NOTARY_PASSWORD"
  else
    xcrun notarytool submit "$out" --wait --keychain-profile "$NOTARIZE_PROFILE"
  fi
  xcrun stapler staple "$out"
fi

rm -rf "$work"
echo "Built $out"
