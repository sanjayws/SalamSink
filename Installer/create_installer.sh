#!/usr/bin/env sh
set -euo pipefail

# Creates installer for different channel versions.
# Run this script from the local SalamSink repo's root directory.
# If this script is not executable from the Terminal, 
# it may need execute permissions first by running this command:
#   chmod +x create_installer.sh

driverName="SalamSink"
# Signing (Ordinexis): set these in the environment. With SIGN=false an UNSIGNED test package is built
# (macOS will warn when opening it; never distribute it to customers).
devTeamID="${DEV_TEAM_ID:-}"                       # Apple Developer team ID of Ordinexis Sdn Bhd
installerIdentity="${INSTALLER_IDENTITY:-$devTeamID}" # "Developer ID Installer: Ordinexis Sdn Bhd (TEAMID)"
appIdentity="${APP_IDENTITY:-$devTeamID}"             # "Developer ID Application: Ordinexis Sdn Bhd (TEAMID)"
sign="${SIGN:-true}"
notarize="${NOTARIZE:-$sign}"                      # notarise signed builds by default
notarizeProfile="${NOTARIZE_PROFILE:-notarize}"    # notarytool keychain profile name
if [ "$sign" = true ] && [ -z "$devTeamID" ]; then
    echo "Set DEV_TEAM_ID (and signing identities), or SIGN=false for an unsigned test build."
    exit 1
fi

pkgbuild_signed() { if [ "$sign" = true ]; then pkgbuild --sign "$installerIdentity" "$@"; else pkgbuild "$@"; fi; }
productbuild_signed() { if [ "$sign" = true ]; then productbuild --sign "$installerIdentity" "$@"; else productbuild "$@"; fi; }
# Notarisation credentials: a notarytool keychain profile (local Mac), or NOTARY_APPLE_ID +
# NOTARY_PASSWORD (app-specific password) in CI.
notary_auth() { if [ -n "${NOTARY_APPLE_ID:-}" ]; then echo "--apple-id $NOTARY_APPLE_ID --password $NOTARY_PASSWORD"; else echo "--keychain-profile $notarizeProfile"; fi; }

############################################################################

# Basic Validation
if [ ! -d SalamSink.xcodeproj ]; then
    echo "This script must be run from the SalamSink repo root folder."
    echo "For example:"
    echo "  cd /path/to/SalamSink"
    echo "  ./Installer/create_installer.sh"
    exit 1
fi

version=`cat VERSION`

#Version Validation6
if [ -z "$version" ]; then
    echo "Could not find version number. VERSION file is missing from repo root or is empty."
    exit 1
fi

# SalamSink ships one variant (2ch); the installer, uninstaller and installer pages all assume it.
for channels in 2; do
    # Env
    ch=$channels"ch"
    driverVartiantName=$driverName$ch
    bundleID="com.ordinexis.$driverVartiantName"
    
    # Build
    xcodebuild \
      -project SalamSink.xcodeproj \
      -configuration Release \
      -target SalamSink CONFIGURATION_BUILD_DIR=build \
      PRODUCT_BUNDLE_IDENTIFIER=$bundleID \
      GCC_PREPROCESSOR_DEFINITIONS='$GCC_PREPROCESSOR_DEFINITIONS 
      kNumber_Of_Channels='$channels' 
      kPlugIn_BundleID=\"'$bundleID'\" 
      kDriver_Name=\"'$driverName'\"'
    
    # Generate a new UUID
    uuid=$(uuidgen)
    awk '{sub(/f399a931-811d-4804-b601-eb8a2cbf2514/,"'$uuid'")}1' build/SalamSink.driver/Contents/Info.plist > Temp.plist
    mv Temp.plist build/SalamSink.driver/Contents/Info.plist
    
    mkdir Installer/root
    driverBundleName=$driverVartiantName.driver
    mv build/SalamSink.driver Installer/root/$driverBundleName
    rm -r build
    
    # Sign
    if [ "$sign" = true ]; then
      codesign --force --deep --options runtime --timestamp --sign "$appIdentity" Installer/root/$driverBundleName
    else
      codesign --force --deep --sign - Installer/root/$driverBundleName   # ad-hoc (Apple Silicon needs a signature)
    fi
    
    # Create package with pkgbuild
    chmod 755 Installer/scripts/preinstall
    chmod 755 Installer/scripts/postinstall
    
    pkgbuild_signed \
      --identifier "$bundleID" \
      --version "$version" \
      --root Installer/root \
      --scripts Installer/scripts \
      --install-location /Library/Audio/Plug-Ins/HAL \
      "Installer/$driverName.pkg"
    rm -r Installer/root
    
    # Create installer with productbuild
    cd Installer
    
    echo "<?xml version=\"1.0\" encoding='utf-8'?>
    <installer-gui-script minSpecVersion='2'>
        <title>$driverName by Ordinexis ($ch) $version</title>
        <welcome file='welcome.html'/>
        <license file='../LICENSE'/>
        <conclusion file='conclusion.html'/>
        <domains enable_anywhere='false' enable_currentUserHome='false' enable_localSystem='true'/>
        <pkg-ref id=\"$bundleID\"/>
        <options customize='never' require-scripts='false' hostArchitectures='x86_64,arm64'/>
        <volume-check>
            <allowed-os-versions>
                <os-version min='12.0'/>
            </allowed-os-versions>
        </volume-check>
        <choices-outline>
            <line choice=\"$bundleID\"/>
        </choices-outline>
        <choice id=\"$bundleID\" visible='true' title=\"$driverName $ch\" start_selected='true'>
            <pkg-ref id=\"$bundleID\"/>
        </choice>
        <pkg-ref id=\"$bundleID\" version=\"$version\" onConclusion='RequireRestart'>$driverName.pkg</pkg-ref>
    </installer-gui-script>" >> distribution.xml
    
    # Build
    installerPkgName="$driverVartiantName-$version.pkg"
    productbuild_signed \
      --distribution distribution.xml \
      --resources . \
      --package-path $driverName.pkg $installerPkgName
    rm distribution.xml
    rm -f $driverName.pkg
    
    # Notarize and Staple
    if [ "$notarize" = true ]; then
        xcrun \
          notarytool submit $installerPkgName \
          --team-id $devTeamID \
          --progress \
          --wait \
          $(notary_auth)
        
        xcrun stapler staple $installerPkgName
    fi

    cd ..
done