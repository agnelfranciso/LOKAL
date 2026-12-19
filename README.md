<div align="center">

<img src="flutter-app/assets/images/lokal_logo.png" alt="LOKAL Logo" width="112" />

# LOKAL

**Free, Ad-Free, 100% Offline Pass & Play + LAN Party Gamebox**

Built with Flutter and an **iOS 27 Liquid Glass** interface.

[![Games](https://img.shields.io/badge/Games-32-0A84FF?style=flat-square)](#game-library)
[![Offline](https://img.shields.io/badge/Mode-100%25%20Offline%20LAN-30D158?style=flat-square)](#offline-lan-multiplayer)
[![Ads](https://img.shields.io/badge/Ads-Zero-FF375F?style=flat-square)](#)

</div>

---

## Overview

**LOKAL** brings 32 party, social deduction, game-night, and date-night games into one minimal, distraction-free app. Play with friends by passing a single phone around (**Pass & Play**) or connect multiple devices on the same Wi-Fi network (**Offline LAN**).

- **Offline gameplay:** No cloud game servers, accounts, or ads. The full app can check GitHub Releases once daily for a newer stable version.
- **Responsive Liquid Glass UI:** Adapts cleanly across phones (2 columns), foldables/tablets (3–4 columns), with automatic frame-timing performance scaling.
- **Custom Game Icons & Haptics:** Every game has its own custom-drawn vector badge and calibrated haptic feedback.

---

## Game Library

| Category | Games Included |
|---|---|
| **Social Deduction (6)** | *Impostor* (Classic, Sus Mode, Timer, In-App/IRL Voting), *Werewolf* (Werewolf & Mafia), *Spy*, *Murder*, *Fake It*, *Fact Impostor* |
| **Party & Group (11)** | *Hot Bomb*, *Hot Bomb Duel* (split-screen), *Truth or Dare*, *Never Have I Ever*, *Who's Most Likely*, *Would You Rather*, *Letterburg*, *$20 Challenge*, *Share or Shot*, *Touchdown*, *Secret Suitcase* |
| **Game Night Classics (10)** | *Tilt It* (forehead tilt + landscape lock), *Charades*, *Who Am I?*, *Wrong Answers Only*, *Ten Tangle*, *Comedy God* (LAN), *Fast Money*, *Go Big*, *Fake Story* (LAN), *Mirror Mirror* |
| **Date Night & Talk (5)** | *Qupid*, *Questions for Love*, *A or B*, *Torment of Choice*, *Discussion Starter* |

---

## Offline LAN Multiplayer

- **In-Game Hosting:** Hosting is built directly into every multiplayer-capable game (no separate Host menu).
- **Public or Private Rooms:** Public rooms use a short discoverable code; private rooms use a high-entropy key and are not exposed through discovery or the room-info endpoint.
- **Single-Game Room Lifecycle:** Each room is dedicated to one game. Hosts can **Replay** or **Close Room**; switching games requires joining a new room code.
- **Network Guard:** Prevents hosting/joining on Mobile Data alone and warns when on a Personal Hotspot (with a direct Host IP fallback).

---

## Custom Word Lists (`CUSTOM.md`)

Unlock **Developer Options** by tapping **LOKAL** 7 times in **Settings → About LOKAL**. Use **Developer Insights** for build/device details, prompt inventory, LAN state, configuration, and local self-checks; **Copy Report** omits IDs, room codes, addresses, names, and prompt text. **Import Custom JSON** remains available for custom lists.

See **[CUSTOM.md](https://github.com/agnelfranciso/LOKAL/blob/master/CUSTOM.md)** for the Master JSON schema and per-game formats.

---

## Build & Run

```bash
cd flutter-app
flutter pub get
flutter test
flutter build apk --debug
```

## License and F-Droid preparation

LOKAL source code is available under the MIT License in [LICENSE](LICENSE).
The main app bundles SF Pro fonts as part of its visual identity; confirm their
redistribution terms before any F-Droid submission. Release builds are no
longer signed with Android debug keys. F-Droid builds must disable the GitHub
Releases update check with
`--dart-define=FDROID_BUILD=true`. This change creates no F-Droid submission or
GitHub release.

```bash
cd flutter-app
flutter build apk --release --dart-define=FDROID_BUILD=true
```

## Android releases

Stable GitHub release tags use `vMAJOR.MINOR.PATCH` (for example, `v1.0.1`).
The main and Lite apps check the latest stable release and ignore drafts and
pre-releases; Lite copies the release link to the clipboard. Attach
ABI-specific APKs for both apps; use names such as
`LOKAL-v1.0.1-arm64-v8a.apk` and
`LOKAL-Lite-v1.0.1-arm64-v8a.apk`. Lite has its own Android application ID so
both variants can be installed together.

Release APKs use a persistent signing key. Generate a keystore outside the
repository, then create `flutter-app/android/key.properties` and
`flutter-app-lite/android/key.properties` with `storeFile`, `storePassword`,
`keyAlias`, and `keyPassword`. These files are ignored by Git. Alternatively,
set `LOKAL_RELEASE_STORE_FILE`, `LOKAL_RELEASE_STORE_PASSWORD`,
`LOKAL_RELEASE_KEY_ALIAS`, and `LOKAL_RELEASE_KEY_PASSWORD` in the build
environment. Keep the keystore backed up securely; losing it prevents signing
future updates for these package IDs. With signing configured, build each
variant with `flutter build apk --release --split-per-abi`. Pass
`--dart-define=LOKAL_VERSION=1.0.1` when building Lite so its update check uses
the release version. Never publish an APK unless signature verification
succeeds.
