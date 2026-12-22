<div align="center">

<img src="flutter-app/assets/images/lokal_logo.png" alt="LOKAL Logo" width="112" />

# LOKAL

**47 offline party games for Android — one phone or local Wi-Fi LAN.**

Zero internet required · Zero ads · Zero accounts · Open source

[![Flutter CI](https://github.com/agnelfranciso/LOKAL/actions/workflows/ci.yml/badge.svg)](https://github.com/agnelfranciso/LOKAL/actions/workflows/ci.yml)
[![Latest Release](https://img.shields.io/github/v/release/agnelfranciso/LOKAL?style=flat-square&color=0A84FF)](https://github.com/agnelfranciso/LOKAL/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-30D158?style=flat-square)](LICENSE)
[![Built with Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Website](https://img.shields.io/badge/Website-lokal--party.vercel.app-FF375F?style=flat-square)](https://lokal-party.vercel.app)

[Website](https://lokal-party.vercel.app) · [Game Library (`LIBRARY.md`)](LIBRARY.md) · [Download APKs](https://github.com/agnelfranciso/LOKAL/releases) · [Custom Word Packs (`CUSTOM.md`)](CUSTOM.md) · [Report a Bug](https://github.com/agnelfranciso/LOKAL/issues/new/choose)

</div>

---

## Why LOKAL?

LOKAL brings 47 social deduction, party, classic, and date-night games together in one fast offline Android app. Play **Pass & Play** on a single phone, or host an **AES-GCM encrypted LAN room** over local Wi-Fi or a mobile hotspot using a 4-character room code.

> *"Software that deserves to be free, free!"* — Agnel Francis

---

## Highlights

- **47 Built-In Games:** Social deduction, audio challenges, motion-sensor tests, trivia, auctions, and classics—all unlocked out of the box.
- **One Phone or Multi-Device LAN:** Pass one phone around, or connect nearby phones with a 4-character room code (or Host IP fallback when hotspots block UDP broadcasts).
- **Encrypted Local State:** Every LAN room derives a per-session AES-GCM key and isolates each player's `privateState` so nobody sees anyone else's secret role.
- **Swipe-Up Privacy Shutter:** Spring-loaded card shutter lets players peek at secret words and snaps shut the moment they let go.
- **Smart Search:** Ranked, typo-tolerant, multi-word search with aliases (e.g., `imposter`, `wavelength`, `taboo`, `mafia`, `kyf`).
- **Deep Customization:** Saved Player Lists with **Randomize Order**, **Family Safe Mode**, and a unified **Custom Word Packs & JSON** editor synced from the LAN host.

---

## Two Editions, One LAN Ecosystem

| Feature | `LOKAL` (`flutter-app`) | `LOKAL Lite` (`flutter-app-lite`) |
|---|---|---|
| **All 47 Games** | Yes | Yes |
| **Offline LAN Cross-Play** | Yes (Host & Join with Lite) | Yes (Host & Join with Main) |
| **UI Style** | Liquid Glass shaders & adaptive motion | Pure Cupertino UI (zero heavy shaders) |
| **Best For** | Modern Android phones & tablets | Older or budget Android devices |
| **Package ID** | `app.lokal.lokal` | `app.lokal.lokal.lite` |

---

## Game Library (47 Games)

| Category | Games Included |
|---|---|
| **Social Deduction (6)** | *Impostor* (Classic, Sus Mode & Timer), *Werewolf* (Werewolf & Mafia), *Spy*, *Murder*, *Fake It*, *Fact Impostor* |
| **Party & Group (17)** | *Hot Bomb*, *Hot Bomb Duel* (split-screen), *Truth or Dare*, *Never Have I Ever*, *Who's Most Likely*, *Would You Rather*, *Letterburg*, *$20 Challenge*, *Share or Shot*, *Touchdown*, *Secret Suitcase*, *Reverse Singing*, *The Chosen One*, *On A Scale*, *Party Mode*, *Majority Rules*, *Know Your Friend*, *Who Wrote That*, *How Long Can You Go*, *Torment of Choice* |
| **Game Night Classics (19)** | *Tilt It* (forehead tilt), *Charades*, *Activity*, *Tabuu*, *Twit*, *Don't Say The Same*, *Unique Answers*, *Steady Hands* (motion sensor), *Who Am I?*, *Wrong Answers Only*, *Ten Tangle*, *Comedy God*, *Fast Money*, *Go Big*, *Fake Story*, *Mirror Mirror* |
| **Date Night & Talk (5)** | *Qupid*, *Questions for Love*, *A or B*, *Discussion Starter* *(hidden from default menu; respects Family Safe Mode)* |

---

## Download

Grab the latest release-signed APKs from **[GitHub Releases](https://github.com/agnelfranciso/LOKAL/releases)** or **[lokal-party.vercel.app](https://lokal-party.vercel.app)**.

- Recommended for most modern Android phones & tablets: **`arm64-v8a`**
- Also provided: `armeabi-v7a`, `x86_64`, and `SHA256SUMS.txt` for both **Main** and **Lite**.

> **Android Play Protect prompt:** On newer Android versions, you may be prompted to scan the app during installation. You can tap **Scan app** and install, or choose **Install without scanning** — LOKAL is open-source and completely safe.

---

## Custom Word Lists (`CUSTOM.md`)

Unlock **Developer Options** by tapping **LOKAL** 7 times in **Settings → About LOKAL**, then open **Custom Word Packs & JSON** to add entries manually or import/export a Master JSON pack.

See **[CUSTOM.md](CUSTOM.md)** for the full JSON schema and all 20 supported game IDs.

---

## Build & Test from Source

```bash
# Main app (use flutter-app-lite for LOKAL Lite)
cd flutter-app
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --split-per-abi
```

---

## License

Released under the [MIT License](LICENSE).
