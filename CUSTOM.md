# Custom Word Lists & Quirks (`CUSTOM.md`)

LOKAL supports importing a **Master JSON** file to add your own custom words, sus words, hints, categories, and prompts to any supported game.

> [!NOTE]
> **LAN Multiplayer Rule:** Only the **Host** needs to import custom word lists. Guests do not need to import anything—when the Host starts a LAN game, the Host's custom words are used for that session.

---

## Master JSON Structure

Create a `.json` file (or paste the JSON directly in **Settings → Developer Options → Import Custom JSON**) using the following structure:

```json
{
  "version": 1,
  "games": {
    "impostor": [
      "Espresso | Latte | Coffee shop drink",
      "Sushi | Sashimi | Japanese raw fish",
      "Skateboard | Longboard | Four-wheeled board"
    ],
    "hot_bomb": [
      "Things in a college backpack",
      "Midnight snacks",
      "90s cartoon characters"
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
    ]
  }
}
```

---

## Game Entry Formats

| Game ID | Format | Example |
|---|---|---|
| `impostor` | `"Word \| Sus Word \| Hint"` | `"Pizza \| Calzone \| Italian baked dish"` |
| `hot_bomb` | `"Category"` | `"Things you find at an airport"` |
| `truth_or_dare` | `"TRUTH: ..."` or `"DARE: ..."` | `"DARE: Do 10 jumping jacks."` |
| `comedy_god` | `"Prompt setup"` | `"A terrible name for a gym:"` |
| `wrong_answers_only` | `"Simple question"` | `"What color is grass?"` |
| `most_likely` | `"Who is most likely to..."` | `"Who is most likely to go viral?"` |
| `would_you_rather` | `"Option A \| Option B"` | `"Fly \| Teleport"` |

---

## How to Import in LOKAL

1. Open **LOKAL** → **Settings**.
2. Scroll to **About LOKAL** and tap **LOKAL** **7 times** to unlock **Developer Options**.
3. Open **Developer Options** → **Import Custom JSON**.
4. Paste your Master JSON and tap **Import Master JSON**.
