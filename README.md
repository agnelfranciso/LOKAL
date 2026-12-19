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

- **No Internet Required:** Zero cloud servers, zero accounts, zero ads.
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
- **Public or Private Rooms:** Toggle **Public LAN Room** (auto-discovered in the **Join** tab via UDP) or **Private** (default—joinable only via a 4-character alphanumeric code).
- **Single-Game Room Lifecycle:** Each room is dedicated to one game. Hosts can **Replay** or **Close Room**; switching games requires joining a new room code.
- **Network Guard:** Prevents hosting/joining on Mobile Data alone and warns when on a Personal Hotspot (with a direct Host IP fallback).

---

## Custom Word Lists (`CUSTOM.md`)

Unlock **Developer Options** by tapping **LOKAL** 7 times in **Settings → About LOKAL**, then open **Import Custom JSON**.

See **[CUSTOM.md](https://github.com/agnelfranciso/LOKAL/blob/master/CUSTOM.md)** for the Master JSON schema and per-game formats.

---

## Build & Run

```bash
cd flutter-app
flutter pub get
flutter test
flutter build apk --debug
```
