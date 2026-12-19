<div align="center">

<img src="flutter-app/assets/images/lokal_logo.png" alt="LOKAL Logo" width="112" />

# LOKAL

**32 free, ad-free Android party games.**

Play together on one phone or connect over local Wi-Fi. Built with Flutter.

[![License: MIT](https://img.shields.io/badge/License-MIT-30D158?style=flat-square)](LICENSE)
[![Flutter](https://img.shields.io/badge/Built%20with-Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Latest release](https://img.shields.io/github/v/release/agnelfranciso/LOKAL?style=flat-square)](https://github.com/agnelfranciso/LOKAL/releases)

</div>

---

## What is LOKAL?

LOKAL puts social deduction, party, game-night, and date-night games in one Android app. Start a **Pass & Play** round on one phone, or host a **LAN room** for friends on the same Wi-Fi network. Gameplay runs locally: no game accounts, ads, or online game servers are required.

The app includes a responsive Liquid Glass interface, custom game icons, haptic feedback, built-in rules, and adjustable player setup. An optional release check uses GitHub when a network connection is available.

---

## Game Library

| Category | Games Included |
|---|---|
| **Social Deduction (6)** | *Impostor* (Classic, Sus Mode, Timer, In-App/IRL Voting), *Werewolf* (Werewolf & Mafia), *Spy*, *Murder*, *Fake It*, *Fact Impostor* |
| **Party & Group (11)** | *Hot Bomb*, *Hot Bomb Duel* (split-screen), *Truth or Dare*, *Never Have I Ever*, *Who's Most Likely*, *Would You Rather*, *Letterburg*, *$20 Challenge*, *Share or Shot*, *Touchdown*, *Secret Suitcase* |
| **Game Night Classics (10)** | *Tilt It* (forehead tilt + landscape lock), *Charades*, *Who Am I?*, *Wrong Answers Only*, *Ten Tangle*, *Comedy God* (LAN), *Fast Money*, *Go Big*, *Fake Story* (LAN), *Mirror Mirror* |
| **Date Night & Talk (5)** | *Qupid*, *Questions for Love*, *A or B*, *Torment of Choice*, *Discussion Starter* |

---

## Play modes

### Pass & Play

Choose a supported game, add players, and pass one device between turns. Game setup and instructions are included in the app.

### Offline LAN

Host or join a room on the same Wi-Fi network. Public rooms can be discovered with a short code; private rooms use a high-entropy key and stay out of room discovery. Rooms are dedicated to one game, with replay and close-room controls for the host. LOKAL warns when a network is unsuitable for local play, such as mobile data without Wi-Fi.

---

## Download

The current release is [LOKAL v1.0.3](https://github.com/agnelfranciso/LOKAL/releases/tag/v1.0.3). It includes installable, debug-signed APKs for Main and Lite on `arm64-v8a`, `armeabi-v7a`, and `x86_64`, with a SHA-256 manifest.

These are Flutter debug builds for testing and direct installation, not production-optimized release builds. Choose the APK for your device architecture. Android requires the signing certificate to match when updating an existing install; switching certificates may require uninstalling the old app and will remove its local data.

---

## Custom Word Lists (`CUSTOM.md`)

Unlock **Developer Options** by tapping **LOKAL** seven times in **Settings → About LOKAL**. **Developer Insights** shows build and device details, game and prompt inventory, LAN state, configuration, and local self-checks. **Copy Report** filters identifiers, room codes, addresses, names, and prompt text. Custom word lists can also be imported as JSON.

See **[CUSTOM.md](https://github.com/agnelfranciso/LOKAL/blob/master/CUSTOM.md)** for the Master JSON schema and per-game formats.

---

## Build from source

```bash
cd flutter-app # use flutter-app-lite for the Lite variant
flutter pub get
flutter test
flutter build apk --debug
```

For ABI-specific release builds:

```bash
flutter build apk --release --split-per-abi
```

The Lite app also needs its release version passed at build time:

```bash
cd flutter-app-lite
flutter build apk --release --split-per-abi --dart-define=LOKAL_VERSION=1.0.3
```

## Signing Android releases

Release builds must be signed with a persistent release key; debug signing is not used as a fallback. Keep the keystore and signing properties outside version control. The Android Gradle configuration accepts ignored `android/key.properties` files or these environment variables:

```text
LOKAL_RELEASE_STORE_FILE
LOKAL_RELEASE_STORE_PASSWORD
LOKAL_RELEASE_KEY_ALIAS
LOKAL_RELEASE_KEY_PASSWORD
```

Use the same signing key for Main and Lite, back it up securely, and verify every APK with `apksigner verify` before publishing. Never publish unsigned APKs as installable releases.

## F-Droid

No F-Droid release has been published. F-Droid builds must disable the GitHub
Releases update check with `--dart-define=FDROID_BUILD=true`. The Main app
bundles SF Pro fonts; review their redistribution terms before any submission.

```bash
cd flutter-app
flutter build apk --release --dart-define=FDROID_BUILD=true
```

## Android releases

Stable releases use `vMAJOR.MINOR.PATCH` tags. The apps check GitHub for newer
stable releases and ignore drafts and pre-releases. Lite has its own Android
application ID, so both variants can be installed together.

The current `v1.0.3` assets are debug-signed and installable for testing. They
are not production release builds. Every APK in the release passed
`apksigner verify`; `SHA256SUMS.txt` contains the downloadable assets' hashes.

## License

LOKAL is free and open source under the [MIT License](LICENSE).
