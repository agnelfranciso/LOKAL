# LOKAL

**LOKAL** is a free, ad-free, 100% offline party and social deduction game suite built with Flutter and an **iOS 27 Liquid Glass** UI (`liquid_glass_widgets`, `CupertinoApp`, `SFPro`).

Play **32 party, social deduction, game-night, and date-night games** either on **one phone (Pass & Play)** or across **multiple phones over offline LAN (Wi-Fi / Personal Hotspot)**.

---

## Key Features

- **32 Complete Games** across 4 categories:
  - **Social Deduction:** *Impostor* (Classic, Sus Mode, Timer, In-App or IRL Voting), *Werewolf* (Werewolf & Mafia themes), *Spy*, *Murder*, *Fake It*, *Fact Impostor*
  - **Party & Group:** *Hot Bomb*, *Hot Bomb Duel* (split-screen), *Truth or Dare*, *Never Have I Ever*, *Who's Most Likely*, *Would You Rather*, *Letterburg*, *$20 Challenge*, *Share or Shot*, *Touchdown*, *Secret Suitcase*
  - **Game Night Classics:** *Tilt It* (accelerometer forehead guessing + landscape lock), *Charades*, *Who Am I?*, *Wrong Answers Only*, *Ten Tangle*, *Comedy God* (LAN), *Fast Money*, *Go Big*, *Fake Story* (LAN), *Mirror Mirror*
  - **Date Night & Talk:** *Qupid*, *Questions for Love*, *A or B*, *Torment of Choice*, *Discussion Starter*
- **Offline LAN Multiplayer:**
  - Host **Public** rooms (auto-discovered in the **Join** tab) or **Private** rooms (4-character alphanumeric code).
  - Single-game room lifecycle: host can **Replay** or **Close Room**; switching games requires a new room code.
  - Built-in Wi-Fi / Hotspot detection and IP fallback.
- **Customizable:**
  - **Player Lists** (multiple named groups), **Family Safe (Under 18)** mode, **Haptics**, **Dark/Light Liquid Glass**, and **Developer Options** for importing custom word lists (see [CUSTOM.md](CUSTOM.md)).

---

## Getting Started

```bash
cd flutter-app
flutter pub get
flutter test
flutter run
```

To build an Android APK:

```bash
flutter build apk --debug
```
