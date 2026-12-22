<div align="center">

<img src="LOKAL/assets/images/lokal_logo.png" alt="LOKAL Logo" width="112" />

# LOKAL

**47 offline party games for Android — one phone or local Wi-Fi LAN.**

Zero internet required · Zero ads · Zero accounts · Open source

[![Flutter CI](https://github.com/agnelfranciso/LOKAL/actions/workflows/ci.yml/badge.svg)](https://github.com/agnelfranciso/LOKAL/actions/workflows/ci.yml)
[![Latest Release](https://img.shields.io/github/v/release/agnelfranciso/LOKAL?style=flat-square&color=0A84FF)](https://github.com/agnelfranciso/LOKAL/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-30D158?style=flat-square)](LICENSE)
[![Built with Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Website](https://img.shields.io/badge/Website-lokal--party.vercel.app-FF375F?style=flat-square)](https://lokal-party.vercel.app)

[Website](https://lokal-party.vercel.app) · [Game Library (`LIBRARY.md`)](LIBRARY.md) · [Download APKs](https://github.com/agnelfranciso/LOKAL/releases) · [Custom Word Packs](https://lokal-party.vercel.app/custom) · [Report a Bug](https://github.com/agnelfranciso/LOKAL/issues/new/choose)

</div>

---

## Why LOKAL?

LOKAL brings 51 social deduction, party, classic, and date-night games together in one fast offline Android app. Play **Pass & Play** on a single phone, or host an **AES-GCM encrypted LAN room** over local Wi-Fi or a mobile hotspot using a 4-character room code.

> *"Software that deserves to be free, free!"* — Agnel Francis

---

## Highlights

- **51 Built-In Games:** Social deduction, audio challenges, motion-sensor tests, trivia, auctions, and classics—all unlocked out of the box.
- **One Phone or Multi-Device LAN:** Pass one phone around, or connect nearby phones with a 4-character room code (or Host IP fallback when hotspots block UDP broadcasts).
- **Encrypted Local State:** Every LAN room derives a per-session AES-GCM key and isolates each player's `privateState` so nobody sees anyone else's secret role.
- **Swipe-Up Privacy Shutter:** Spring-loaded card shutter lets players peek at secret words and snaps shut the moment they let go.
- **Smart Search:** Ranked, typo-tolerant, multi-word search with aliases (e.g., `imposter`, `wavelength`, `taboo`, `mafia`, `kyf`).
- **Deep Customization:** Saved Player Lists with **Randomize Order**, **Family Safe Mode**, and a unified **Custom Word Packs & JSON** editor synced from the LAN host.

---

## Two Editions, One LAN Ecosystem

| Feature | `LOKAL` (`LOKAL/`) | `LOKAL Lite` (`LOKAL Lite/`) |
|---|---|---|
| **All 47 Games** | Yes | Yes |
| **Offline LAN Cross-Play** | Yes (Host & Join with Lite) | Yes (Host & Join with Main) |
| **UI Style** | Liquid Glass shaders & adaptive motion | Pure Cupertino UI (zero heavy shaders) |
| **Best For** | Modern Android phones & tablets | Older or budget Android devices |
| **Package ID** | `com.agnelfrancis.lokal` | `com.agnelfrancis.lokal.lite` |

---

## Screenshots

| Game Library (47 Games) | Swipe-Up Privacy Shutter | Player Tag & Colors |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.jpg" alt="LOKAL Home Screen" width="240" /> | <img src="docs/screenshots/shutter.jpg" alt="Swipe-Up Privacy Shutter" width="240" /> | <img src="docs/screenshots/onboarding.jpg" alt="Player Setup" width="240" /> |

---

## Game Library (51 Games)

| Category | Games Included |
|---|---|
| **Social Deduction (6)** | *Impostor* (Classic, Sus & Timer Modes), *Werewolf* (Werewolf & Mafia), *Spy*, *Murder*, *Fake It*, *Fact Impostor* |
| **Party & Group (23)** | *Hot Bomb*, *Hot Bomb Duel* (split-screen), *Truth or Dare*, *Never Have I Ever*, *Who's Most Likely*, *Would You Rather*, *Letterburg*, *$20 Challenge*, *Share or Shot*, *Touchdown*, *Secret Suitcase*, *Reverse Singing*, *The Chosen One*, *On A Scale*, *Party Mode*, *Torment of Choice*, *Majority Rules*, *Know Your Friend*, *Who Wrote That*, *How Long Can You Go*, *Doodle Rush* (LAN draw & guess), *Sketch Chain* (LAN telephone pictionary), *Cut & Continue* (LAN sentence cliffhanger relay) |
| **Game Night Classics (18)** | *Tilt It* (forehead tilt), *Charades*, *Who Am I?*, *Wrong Answers Only*, *Ten Tangle*, *Comedy God*, *Fast Money*, *Go Big*, *Fake Story*, *Mirror Mirror*, *Don't Say The Same*, *Tabuu*, *Activity*, *Twit*, *Steady Hands* (motion sensor), *Unique Answers*, *Clash!* (LAN-only card game), *Street Deal* (LAN property & deal card game) |
| **Date Night & Talk (4)** | *Qupid*, *Questions for Love*, *A or B*, *Discussion Starter* *(hidden from default menu; respects Family Safe Mode)* |

---

## Download

Grab the latest release-signed APKs from **[GitHub Releases](https://github.com/agnelfranciso/LOKAL/releases)** or **[lokal-party.vercel.app](https://lokal-party.vercel.app)**.

- Recommended for most modern Android phones & tablets: **`arm64-v8a`**
- Also provided: `armeabi-v7a`, `x86_64`, and `SHA256SUMS.txt` for both **Main** and **Lite**.

> **Android Play Protect prompt:** On newer Android versions, you may be prompted to scan the app during installation. You can tap **Scan app** and install, or choose **Install without scanning** — LOKAL is open-source and completely safe.

---

## Custom Word Lists

Unlock **Developer Options** by tapping **LOKAL** 7 times in **Settings → About LOKAL**, then open **Custom Word Packs & JSON** to add entries manually or import/export a Master JSON pack.

See the **[Custom Word Packs Guide](https://lokal-party.vercel.app/custom)** for the full copyable JSON schema and all 20 supported game IDs.

---

## Build & Test from Source

```bash
# Main app (use "LOKAL Lite" for LOKAL Lite)
cd LOKAL
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --split-per-abi
```

---

## License

Released under the [MIT License](LICENSE).
