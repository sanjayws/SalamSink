# Salam Audio Router by Ordinexis

Salam Audio Router is a macOS virtual audio cable made for **SalamAI Online Meetings**. It lets SalamAI send your translated
voice into a Zoom, Microsoft Teams or Google Meet call as your microphone, with no extra delay.

Salam Audio Router is a modified version of [BlackHole](https://github.com/ExistentialAudio/BlackHole) by Existential Audio
Inc., distributed under the GNU General Public License v3.0. It is not affiliated with or endorsed by Existential
Audio Inc.

## How it is used with SalamAI

1. Install Salam Audio Router and restart your Mac.
2. In SalamAI open **Translate → Online Meetings → Use this computer**. Salam Audio Router is suggested as the output for
   "They hear".
3. In your meeting app, choose **Salam Audio Router** as the microphone. Zoom: turn on **Original sound**. Teams: set
   noise suppression to **Low** or **Off**.
4. Wear headphones.

Full guide: <https://salam-console.cosinechat.com/docs/>

## Features

- 2 channels (other channel counts can be built from source with `kNumber_Of_Channels`)
- Sample rates from 8 kHz to 768 kHz
- Zero additional driver latency
- Apple Silicon and Intel; macOS 12 Monterey and newer
- No kernel extensions or changes to system security
- Installs alongside BlackHole without conflict (own names, bundle identifiers and plug-in UUID)

## Install

Download the signed installer `SalamAudioRouter2ch-<version>.pkg` from SalamAI (Online Meetings → Use this computer),
run it, and restart your Mac.

### Uninstall

Run the Salam Audio Router uninstaller package, or delete `/Library/Audio/Plug-Ins/HAL/SalamAudioRouter2ch.driver` and restart
CoreAudio with `sudo killall -9 coreaudiod`.

## Build from source

Requirements: macOS 12 or newer with Xcode.

```bash
xcodebuild -project SalamAudioRouter.xcodeproj -configuration Release -target SalamAudioRouter \
  CONFIGURATION_BUILD_DIR=build CODE_SIGNING_ALLOWED=NO
codesign --force --deep --sign - build/SalamAudioRouter.driver
sudo rm -rf /Library/Audio/Plug-Ins/HAL/SalamAudioRouter2ch.driver
sudo ditto build/SalamAudioRouter.driver /Library/Audio/Plug-Ins/HAL/SalamAudioRouter2ch.driver
sudo killall -9 coreaudiod
```

### Installer packages

```bash
# Unsigned test packages (for your own Mac only):
SIGN=false bash Installer/create_installer.sh
SIGN=false bash Uninstaller/create_uninstaller.sh

# Signed and notarised customer packages (Developer ID):
SIGN=true DEV_TEAM_ID=TEAMID \
APP_IDENTITY="Developer ID Application: <company> (TEAMID)" \
INSTALLER_IDENTITY="Developer ID Installer: <company> (TEAMID)" \
NOTARIZE_PROFILE="your-notarytool-profile" \
bash Installer/create_installer.sh
```

The installer builds the 2-channel driver `SalamAudioRouter2ch` with bundle identifier
`com.ordinexis.SalamAudioRouter2ch` and its own plug-in UUID. Pushing a tag `vX.Y.Z` (equal to `VERSION`) runs the
GitHub Actions release build, which signs and notarises with the repository secrets `APPLE_CERTS_P12_BASE64`,
`APPLE_CERTS_P12_PASSWORD`, `APPLE_TEAM_ID`, `APPLE_APP_IDENTITY`, `APPLE_INSTALLER_IDENTITY`, `NOTARY_APPLE_ID` and
`NOTARY_PASSWORD`, and attaches the installer, uninstaller, source archive and checksums to the release.

### Build-time options

These pre-compiler constants can be passed with `GCC_PREPROCESSOR_DEFINITIONS`:
`kDisplay_Name` (the name people see), `kDriver_Name` (identifiers; no spaces), `kPlugIn_BundleID` (must match the target bundle ID), `kPlugIn_Icon`, `kDevice_Name`,
`kDevice_IsHidden`, `kDevice_HasInput`, `kDevice_HasOutput`, `kDevice2_*`, `kLatency_Frame_Size`,
`kNumber_Of_Channels`, `kSampleRates`.

## Licence and attribution

- Salam Audio Router © 2026 Ordinexis Sdn Bhd (modifications and Salam Audio Router branding).
- Based on BlackHole © 2019–2026 Existential Audio Inc.
- Licensed under the GNU General Public License v3.0 — see [LICENSE](LICENSE). The complete source code of every
  Salam Audio Router release is published in this repository.
- "BlackHole" and its branding belong to Existential Audio Inc. and are not used for Salam Audio Router.
