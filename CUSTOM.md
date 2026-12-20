# Custom Word Lists & Packs (`CUSTOM.md`)

LOKAL supports importing a **Master JSON** file (or editing packs manually in-app) to add your own custom words, sus words, hints, categories, and prompts to any supported game.

> [!NOTE]
> **LAN Multiplayer Rule:** Only the **Host** needs to import custom word lists. Guests do not need to import anything—when the Host starts a LAN game, the Host's custom words are used for that session.

---

## Master JSON Structure

Create a `.json` file (or paste/edit directly in **Settings → Developer Options → Custom Word Packs & JSON**) using the following structure:

```json
{
  "version": 1,
  "games": {
    "impostor": [
      "Espresso | Latte | Coffee shop drink",
      "Sushi | Sashimi | Japanese raw fish",
      "Skateboard | Longboard | Four-wheeled board"
    ],
    "reverse_singing": [
      "Happy birthday to you",
      "Dancing in the moonlight"
    ],
    "who_wrote_that": [
      "The worst gift for a teacher",
      "A rejected ice cream flavor"
    ],
    "unique_answers": [
      "Animals",
      "Things in a Kitchen"
    ],
    "dont_say_same": [
      "Name a pizza topping",
      "Name a capital city"
    ],
    "go_big": [
      "Biggest animal you think you could carry for 10 steps?",
      "Largest object that could fit inside a backpack?"
    ],
    "chosen_one": [
      "Who would survive longest in a zombie apocalypse?",
      "Who is most likely to accidentally text the wrong group chat?"
    ],
    "charades": [
      "Juggling",
      "Astronaut",
      "Rollercoaster"
    ],
    "activity": [
      "Surfing",
      "Dentist",
      "Karaoke"
    ],
    "hot_bomb": [
      "Things in a college backpack",
      "Midnight snacks"
    ],
    "who_am_i": [
      "Albert Einstein",
      "Sherlock Holmes"
    ],
    "truth_or_dare": [
      "TRUTH: What is the funniest rumor you heard about yourself?",
      "DARE: Speak in a movie trailer voice for the next 2 rounds."
    ],
    "comedy_god": [
      "The worst Wi-Fi password for a dentist office:",
      "An honest slogan for Monday mornings:"
    ],
    "wrong_answers_only": [
      "What planet do humans live on?",
      "What do bees make?"
    ],
    "most_likely": [
      "Who is most likely to forget their own birthday?"
    ],
    "would_you_rather": [
      "Only speak in whispers | Only shout everything"
    ],
    "never_have_i_ever": [
      "Never have I ever texted the wrong person."
    ],
    "share_or_shot": [
      "Share your most embarrassing autocorrect fail."
    ],
    "questions_for_love": [
      "What small habit of mine makes you smile?"
    ],
    "discussion_starter": [
      "What is a skill you wish everyone learned in school?"
    ]
  }
}
```

---

## Supported Game IDs & Entry Formats

| Game ID | Format | Example |
|---|---|---|
| `impostor` | `"Word \| Sus Word \| Hint"` | `"Pizza \| Calzone \| Italian baked dish"` |
| `reverse_singing` | `"Phrase or lyric"` | `"Never gonna give you up"` |
| `who_wrote_that` | `"Funny prompt"` | `"A terrible name for a pet goldfish"` |
| `unique_answers` | `"Category name"` | `"Musical Artists or Bands"` |
| `dont_say_same` | `"Category prompt"` | `"Name a classic breakfast food"` |
| `go_big` | `"Biggest-answer prompt"` | `"Heaviest thing you have ever lifted?"` |
| `chosen_one` | `"Prophecy / vote prompt"` | `"Who has the best poker face?"` |
| `charades` | `"Word or action"` | `"Skateboarding"` |
| `activity` | `"Word or action"` | `"Time Machine"` |
| `hot_bomb` | `"Category"` | `"Things you find at an airport"` |
| `who_am_i` | `"Person / character"` | `"Cleopatra"` |
| `wrong_answers_only` | `"Simple question"` | `"What color is grass?"` |
| `comedy_god` | `"Prompt setup"` | `"A terrible name for a gym:"` |
| `truth_or_dare` | `"TRUTH: ..."` or `"DARE: ..."` | `"DARE: Do 10 jumping jacks."` |
| `most_likely` | `"Who is most likely to..."` | `"Who is most likely to go viral?"` |
| `would_you_rather` | `"Option A \| Option B"` | `"Fly \| Teleport"` |
| `never_have_i_ever` | `"Statement"` | `"Never have I ever missed a flight."` |
| `share_or_shot` | `"Challenge prompt"` | `"Show the last photo you took."` |
| `questions_for_love` | `"Date-night question"` | `"What is your favorite memory of us?"` |
| `discussion_starter` | `"Icebreaker prompt"` | `"What movie can you rewatch forever?"` |

---

## How to Import or Edit in LOKAL

1. Open **LOKAL** → **Settings**.
2. Scroll to **About LOKAL** and tap **LOKAL** **7 times** to unlock **Developer Options**.
3. Open **Developer Options** → **Custom Word Packs & JSON**.
4. Either add/edit entries per game in the **Manual Editor**, or switch to **Master JSON** to paste/import/export your full JSON pack.
5. *(Optional)* Toggle **Replace Built-In Words** in Developer Options if you want only your custom entries to appear instead of mixing them with LOKAL's built-in decks.
