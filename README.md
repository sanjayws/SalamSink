# SalamSink by Ordinexis

SalamSink is a macOS virtual audio cable made for **SalamAI Online Meetings**. It lets SalamAI send your translated
voice into a Zoom, Microsoft Teams or Google Meet call as your microphone, with no extra delay.

SalamSink is a modified version of [BlackHole](https://github.com/ExistentialAudio/BlackHole) by Existential Audio
Inc., distributed under the GNU General Public License v3.0. It is not affiliated with or endorsed by Existential
Audio Inc.

## How it is used with SalamAI

1. Install SalamSink and restart your Mac.
2. In SalamAI open **Translate → Online Meetings → Use this computer**. SalamSink is suggested as the output for
   "They hear".
3. In your meeting app, choose **SalamSink 2ch** as the microphone. Zoom: turn on **Original sound**. Teams: set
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

Download the signed installer `SalamSink2ch-<version>.pkg` from Ordinexis, run it, and restart your Mac.

### Uninstall

Run the SalamSink uninstaller package, or delete `/Library/Audio/Plug-Ins/HAL/SalamSink2ch.driver` and restart
CoreAudio with `sudo killall -9 coreaudiod`.

## Build from source

Requirements: macOS with Xcode, and an Apple Developer ID for signing.

```bash
xcodebuild -project SalamSink.xcodeproj -configuration Release -target SalamSink CONFIGURATION_BUILD_DIR=build
sudo rm -rf /Library/Audio/Plug-Ins/HAL/SalamSink2ch.driver
sudo ditto build/SalamSink.driver /Library/Audio/Plug-Ins/HAL/SalamSink2ch.driver
sudo killall -9 coreaudiod
```

### Signed and notarised installer

```bash
# Edit devTeamID / notarize settings at the top of the script first.
bash Installer/create_installer.sh
bash Uninstaller/create_uninstaller.sh
```

The installer script builds the 2-channel driver `SalamSink2ch` with bundle identifier `com.ordinexis.SalamSink2ch`
and its own plug-in UUID, signs it, and optionally notarises it.

### Build-time options

These pre-compiler constants can be passed with `GCC_PREPROCESSOR_DEFINITIONS`:
`kDriver_Name`, `kPlugIn_BundleID` (must match the target bundle ID), `kPlugIn_Icon`, `kDevice_Name`,
`kDevice_IsHidden`, `kDevice_HasInput`, `kDevice_HasOutput`, `kDevice2_*`, `kLatency_Frame_Size`,
`kNumber_Of_Channels`, `kSampleRates`.

## Licence and attribution

- SalamSink © 2026 Ordinexis Sdn Bhd (modifications and SalamSink branding).
- Based on BlackHole © 2019–2026 Existential Audio Inc.
- Licensed under the GNU General Public License v3.0 — see [LICENSE](LICENSE). The complete source code of every
  SalamSink release is published in this repository.
- "BlackHole" and its branding belong to Existential Audio Inc. and are not used for SalamSink.
