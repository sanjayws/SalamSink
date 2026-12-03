#!/bin/bash
# Builds the Salam Audio Router uninstaller package from the repo root, using the committed hook
# Uninstaller/Scripts/postinstall (removes /Library/Audio/Plug-Ins/HAL/SalamAudioRouter2ch.driver).
# Same signing environment as Installer/create_installer.sh (SIGN, INSTALLER_IDENTITY, NOTARIZE,
# DEV_TEAM_ID, NOTARIZE_PROFILE or NOTARY_APPLE_ID + NOTARY_PASSWORD).
set -eu

sign="${SIGN:-}"
notarize="${NOTARIZE:-$sign}"
case "$sign" in true|false) ;; *) echo "Set SIGN=true or SIGN=false."; exit 1;; esac
case "$notarize" in true|false) ;; *) echo "NOTARIZE must be true or false."; exit 1;; esac
if [ "$sign" = false ] && [ "$notarize" = true ]; then echo "An unsigned build cannot be notarised."; exit 1; fi
[ "$sign" = false ] || : "${INSTALLER_IDENTITY:?Set INSTALLER_IDENTITY}"
if [ "$notarize" = true ]; then
  if [ -n "${NOTARY_APPLE_ID:-}" ]; then : "${NOTARY_PASSWORD:?Set NOTARY_PASSWORD}"; : "${DEV_TEAM_ID:?Set DEV_TEAM_ID}"; else : "${NOTARIZE_PROFILE:?Set NOTARIZE_PROFILE}"; fi
fi
[ -d SalamAudioRouter.xcodeproj ] || { echo "Run from the repository root: bash Uninstaller/create_uninstaller.sh"; exit 1; }
version="$(cat VERSION)"
[ -n "$version" ] || { echo "VERSION file is missing or empty."; exit 1; }
chmod 755 Uninstaller/Scripts/postinstall

id="com.ordinexis.SalamAudioRouter2ch.Uninstaller"
if [ "$sign" = true ]; then
  out="Uninstaller/SalamAudioRouter2ch-Uninstaller-$version.pkg"
  pkgbuild --nopayload --scripts Uninstaller/Scripts --sign "$INSTALLER_IDENTITY" --identifier "$id" --version "$version" "$out"
else
  out="Uninstaller/SalamAudioRouter2ch-Uninstaller-$version-UNSIGNED-TEST.pkg"
  pkgbuild --nopayload --scripts Uninstaller/Scripts --identifier "$id" --version "$version" "$out"
fi

if [ "$notarize" = true ]; then
  if [ -n "${NOTARY_APPLE_ID:-}" ]; then
    xcrun notarytool submit "$out" --wait --team-id "$DEV_TEAM_ID" --apple-id "$NOTARY_APPLE_ID" --password "$NOTARY_PASSWORD"
  else
    xcrun notarytool submit "$out" --wait --keychain-profile "$NOTARIZE_PROFILE"
  fi
  xcrun stapler staple "$out"
fi
echo "Built $out"
