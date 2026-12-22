import 'package:flutter/cupertino.dart';
import '../theme/lokal_theme.dart';

enum GameCategory {
  deduction('Social Deduction', 'Deduction', CupertinoIcons.eye_fill,
      LokalTheme.pink),
  party('Party & Group', 'Party', CupertinoIcons.flame_fill, LokalTheme.orange),
  classics('Game Night Classics', 'Classics',
      CupertinoIcons.game_controller_solid, LokalTheme.blue),
  couples('Date Night & Talk', 'Date Night', CupertinoIcons.heart_fill,
      LokalTheme.purple);

  final String title;
  final String shortTitle;
  final IconData icon;
  final Color accent;
  const GameCategory(this.title, this.shortTitle, this.icon, this.accent);
}

enum PlayModeSupport {
  passAndPlay('One Phone'),
  lanOnly('LAN Only'),
  both('1 Phone / LAN');

  final String label;
  const PlayModeSupport(this.label);

  bool get supportsPassAndPlay => this != PlayModeSupport.lanOnly;
  bool get supportsLan => this != PlayModeSupport.passAndPlay;
}

class GameInfo {
  final String id;
  final String title;
  final String tagline;
  final GameCategory category;
  final PlayModeSupport mode;
  final int minPlayers;
  final int maxPlayers;
  final int durationMins;
  final IconData icon;
  final Color accent;
  final List<String> rules;
  final bool featured;
  final bool isAdultOption;

  const GameInfo({
    required this.id,
    required this.title,
    required this.tagline,
    required this.category,
    required this.mode,
    required this.minPlayers,
    required this.maxPlayers,
    required this.durationMins,
    required this.icon,
    required this.accent,
    required this.rules,
    this.featured = false,
    this.isAdultOption = false,
  });

  String get playerRange => minPlayers == maxPlayers
      ? '$minPlayers players'
      : '$minPlayers–$maxPlayers players';
}

class GameCatalog {
  static const List<GameInfo> all = [
    // ==================== SOCIAL DEDUCTION (6) ====================
    GameInfo(
      id: 'impostor',
      title: 'Impostor',
      tagline: 'One secret word. One bluffer. Classic, Sus & Timer modes.',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.person_crop_circle_badge_exclam,
      accent: Color(0xFFFF375F),
      featured: true,
      rules: [
        'Everyone receives the same secret word — except the Impostor.',
        'Classic: Impostor gets no word (optional category hint). Sus Mode: Impostor gets a slightly different look-alike word!',
        'Take turns saying a single clue word aloud without giving the secret away.',
        'Timer Mode limits each discussion round. Vote out the Impostor — caught Impostors get one last guess at the word!',
      ],
    ),
    GameInfo(
      id: 'werewolf',
      title: 'Werewolf',
      tagline: 'Guided Village vs. Wolves social deduction (Mafia mode too).',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 4,
      maxPlayers: 18,
      durationMins: 15,
      icon: CupertinoIcons.moon_stars_fill,
      accent: Color(0xFF5E5CE6),
      featured: true,
      rules: [
        'LOKAL runs the full game as your digital Game Master — switch between Werewolf and Mafia themes.',
        'Night Phase: Wolves pick a victim, Seer inspects someone, Doctor protects one player, optional Witch & Hunter act.',
        'Day Phase: Hear the dawn report, debate freely, and vote to eliminate one suspect.',
        'Villagers win by eliminating all Wolves; Wolves win when they outnumber or equal the remaining Village.',
      ],
    ),
    GameInfo(
      id: 'spy',
      title: 'Spy',
      tagline: 'Spot the secret Spy who doesn’t know the location.',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 8,
      icon: CupertinoIcons.search_circle_fill,
      accent: Color(0xFF40C8E0),
      rules: [
        'Every civilian gets the same secret Location and a unique Role inside it.',
        'The Spy sees only "YOU ARE THE SPY" plus a reference list of possible locations.',
        'Ask each other clever yes/no or short questions about the location.',
        'At any moment, the Spy can stop the clock to guess the location — or the group votes out the Spy!',
      ],
    ),
    GameInfo(
      id: 'murder',
      title: 'Murder',
      tagline: 'Wink-murder whodunit with paired accusations.',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 4,
      maxPlayers: 16,
      durationMins: 10,
      icon: CupertinoIcons.exclamationmark_triangle_fill,
      accent: Color(0xFFFF453A),
      rules: [
        'Secret roles are dealt: one Murderer and the rest Civilians.',
        'The Murderer kills with a wink. Victims wait 2 seconds, then cross their arms.',
        'Two Civilians raise their arms and point to the same suspect together. Wrong pair? Both are out.',
        'The game ends when all Murderers or all Civilians are out.',
      ],
    ),
    GameInfo(
      id: 'fake_it',
      title: 'Fake It',
      tagline: 'Blend your fake answer in with the real prompt.',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.doc_text_search,
      accent: Color(0xFFBF5AF2),
      rules: [
        'All players see the same question — except the Faker, who sees a slightly different related question.',
        'Everyone writes a short answer secretly, then all answers are revealed under the REAL question.',
        'Laugh at the mismatched answer, interrogate everyone, and vote out who had to Fake It!',
      ],
    ),
    GameInfo(
      id: 'fact_impostor',
      title: 'Fact Impostor',
      tagline: 'Everyone gets a topic; the Impostor invents a fake fact.',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 8,
      icon: CupertinoIcons.lightbulb_fill,
      accent: Color(0xFFFF9F0A),
      rules: [
        'Each player receives their own topic and real trivia fact — except the Fact Impostor.',
        'The Impostor only receives a topic and must invent a convincing fake fact about it!',
        'Share your facts aloud, interrogate everyone, and vote out who made theirs up!',
      ],
    ),

    // ==================== PARTY & GROUP (11) ====================
    GameInfo(
      id: 'hot_bomb',
      title: 'Hot Bomb',
      tagline: 'Name something in the category and pass before it blows!',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 5,
      icon: CupertinoIcons.flame_fill,
      accent: Color(0xFFFF453A),
      featured: true,
      rules: [
        'A category appears and the secret fuse begins burning with ticking haptics.',
        'The hidden fuse lasts 5–30 seconds; two short fuses never occur back to back.',
        'Say a valid item that hasn’t been said yet, tap PASS, and hand the phone to the next player.',
        'Lose a life when the bomb explodes. When someone loses all 3, the player with most lives wins.',
      ],
    ),
    GameInfo(
      id: 'hot_bomb_duel',
      title: 'Hot Bomb Duel',
      tagline: '2-player face-to-face split-screen fuse showdown.',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 2,
      durationMins: 4,
      icon: CupertinoIcons.bolt_horizontal_circle_fill,
      accent: Color(0xFFFF9F0A),
      rules: [
        'Put the phone flat on the table between 2 players — top side is flipped 180°.',
        'When the bomb is on your side, shout an item matching the category and tap your half to lob it back.',
        'No timer shown! First player to lose all 3 lives loses the duel.',
      ],
    ),
    GameInfo(
      id: 'truth_or_dare',
      title: 'Truth or Dare',
      tagline: 'Classic prompts across Family, Friends & Spicy decks.',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 10,
      icon: CupertinoIcons.sparkles,
      accent: Color(0xFFFF375F),
      isAdultOption: true,
      rules: [
        'Pick whose turn it is and choose Truth or Dare.',
        'Complete the card for +1 point, or skip it and take a penalty.',
        'Pass the phone to the next player when the turn ends.',
      ],
    ),
    GameInfo(
      id: 'never_have_i_ever',
      title: 'Never Have I Ever',
      tagline: '5 lives each. Tap honestly and watch who folds first.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 10,
      icon: CupertinoIcons.hand_raised_fill,
      accent: Color(0xFF0A84FF),
      isAdultOption: true,
      rules: [
        'Every player starts with 5 fingers (lives).',
        'Read the "Never have I ever..." card. Everyone who HAS done it loses a finger.',
        'In LAN mode, vote privately on your own phone before the dramatic group reveal!',
      ],
    ),
    GameInfo(
      id: 'most_likely',
      title: "Who's Most Likely",
      tagline: 'Point on 3 — or vote secretly on LAN for the reveal.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.person_3_fill,
      accent: Color(0xFF30D158),
      isAdultOption: true,
      rules: [
        'A "Who is most likely to..." prompt appears.',
        'On one phone: count down 3–2–1, everyone points at once, then tap who got the most votes.',
        'On LAN: everyone votes secretly on their device and sees a live bar-chart reveal!',
      ],
    ),
    GameInfo(
      id: 'would_you_rather',
      title: 'Would You Rather',
      tagline: 'Wild A-vs-B dilemmas with instant live vote splits.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.arrow_left_right_circle_fill,
      accent: Color(0xFF5E5CE6),
      rules: [
        'Debate two impossible, hilarious, or absurd choices.',
        'On LAN: lock in your choice privately to see the animated percentage split.',
        'On one phone: tally the room vote and tap next card.',
      ],
    ),
    GameInfo(
      id: 'letterburg',
      title: 'Letterburg',
      tagline: 'Verbal Scattergories: category + random letter + race!',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 10,
      durationMins: 7,
      icon: CupertinoIcons.textformat_abc,
      accent: Color(0xFF40C8E0),
      rules: [
        'A random letter and category appear on screen.',
        'Shout a matching word starting with that letter; there is no round timer.',
        'Tap the player who nailed it first to award a point. First to 5 points wins.',
      ],
    ),
    GameInfo(
      id: 'twenty_challenge',
      title: r'$20 Challenge',
      tagline: r'Build the best loadout with exactly $20 play money.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 8,
      icon: CupertinoIcons.money_dollar_circle_fill,
      accent: Color(0xFF30D158),
      featured: true,
      rules: [
        r'Choose a theme; ten items are auctioned one at a time.',
        r'Each player starts with $20. Bid aloud, then record who bought each item and for how much.',
        'Compare the completed teams and vote for the strongest build.',
      ],
    ),
    GameInfo(
      id: 'share_or_shot',
      title: 'Share or Shot',
      tagline: 'Spill the story or take the forfeit (Family Safe supported).',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 10,
      icon: CupertinoIcons.chat_bubble_2_fill,
      accent: Color(0xFFFF375F),
      isAdultOption: true,
      rules: [
        'A bold personal question appears for the active player.',
        'Answer honestly out loud (Share) or take a penalty/forfeit (Sip / Dare / Shot).',
        'Family Safe mode in Settings swaps Shot labels to family-friendly forfeits.',
      ],
    ),
    GameInfo(
      id: 'touchdown',
      title: 'Touchdown',
      tagline: 'Sprint 100 yards with rapid-fire category answers.',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 6,
      icon: CupertinoIcons.sportscourt_fill,
      accent: Color(0xFF30D158),
      rules: [
        'Each valid word advances your drive by +10 yards toward the 100-yard End Zone!',
        'Beat the clock to reach a Touchdown and score 7 points.',
        'Tap the gear icon mid-game to tweak the round timer or swap categories anytime.',
      ],
    ),
    GameInfo(
      id: 'secret_suitcase',
      title: 'Secret Suitcase',
      tagline: 'Crack the hidden rule of what fits inside the suitcase!',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.briefcase_fill,
      accent: Color(0xFFFF9F0A),
      rules: [
        'One Keeper sees a secret pattern rule (like double letters or things that are red) and gives one starter item that fits.',
        'Players take turns asking "Does [item] fit in my suitcase?" while the Keeper answers Yes or No.',
        'First player to crack the hidden pattern wins the round!',
      ],
    ),
    GameInfo(
      id: 'reverse_singing',
      title: 'Reverse Singing',
      tagline: 'Sing backwards, mimic the weird sounds, then flip it!',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.waveform,
      accent: Color(0xFFFF2D55),
      rules: [
        'Player 1 records a short song lyric or phrase.',
        'The app plays it completely backwards; Player 2 listens and records their best imitation of the backward audio.',
        'Flip Player 2’s imitation forward for the hilarious reveal!',
      ],
    ),
    GameInfo(
      id: 'chosen_one',
      title: 'The Chosen One',
      tagline: 'Vote who fits the prophecy and crown The Chosen One.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.star_circle_fill,
      accent: Color(0xFFFFD60A),
      rules: [
        'A hilarious prophecy or trait prompt appears on screen.',
        'Everyone votes on who fits it best — that player is crowned The Chosen One!',
      ],
    ),
    GameInfo(
      id: 'on_a_scale',
      title: 'On A Scale',
      tagline: 'Give a clue to hit the secret 1–10 spot on the spectrum.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 14,
      durationMins: 10,
      icon: CupertinoIcons.slider_horizontal_3,
      accent: Color(0xFF30D158),
      rules: [
        'Two opposite extremes appear (like Cold vs. Hot) and the Psychic peeks at a hidden target from 1 to 10.',
        'The Psychic gives one clue, then the group slides the dial to guess the exact number!',
      ],
    ),
    GameInfo(
      id: 'party_mode',
      title: 'Party Mode',
      tagline: 'Non-stop roulette of Truths, Dares, Most Likely & Wildcards.',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 12,
      icon: CupertinoIcons.sparkles,
      accent: Color(0xFFBF5AF2),
      rules: [
        'Each turn draws a surprise Truth, Dare, Never Have I Ever, Most Likely, or group Wildcard card.',
        'Complete the challenge to score +1 point or skip!',
      ],
    ),
    GameInfo(
      id: 'majority_rules',
      title: 'Majority Rules',
      tagline: 'Guess what most of the group will pick within 10 seconds!',
      category: GameCategory.party,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.chart_bar_fill,
      accent: Color(0xFF0A84FF),
      rules: [
        'Every phone shows the same 4-option question and a 10-second timer.',
        'Pick in secret — all answers reveal together with a live bar chart.',
        'Everyone who picked the most popular option (including ties) scores +1 point!',
      ],
    ),
    GameInfo(
      id: 'know_your_friend',
      title: 'Know Your Friend',
      tagline: 'Secretly rank 5 items and see if your friend knows your order!',
      category: GameCategory.party,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.person_2_fill,
      accent: Color(0xFFFF9F0A),
      rules: [
        'The Subject secretly ranks 5 everyday items from #1 (Favorite) to #5.',
        'Pass the phone to a Guesser to predict the exact same order.',
        'Score +2 points per exact match and +1 point for each item one spot off!',
      ],
    ),
    GameInfo(
      id: 'who_wrote_that',
      title: 'Who Wrote That',
      tagline: 'Guess which friend wrote each anonymous answer!',
      category: GameCategory.party,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 14,
      durationMins: 10,
      icon: CupertinoIcons.question_square_fill,
      accent: Color(0xFFBF5AF2),
      rules: [
        'Everyone secretly writes an answer to the funny prompt.',
        'Answers appear one by one in random order without names — guess the author!',
        'Score +1 for each right guess; authors get +1 per fooled player (0 if everyone guessed right!).',
      ],
    ),
    GameInfo(
      id: 'how_long_can_you_go',
      title: 'How Long Can You Go',
      tagline: 'Live LAN auction where every new bid resets a 5s timer!',
      category: GameCategory.party,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 16,
      durationMins: 10,
      icon: CupertinoIcons.hammer_fill,
      accent: Color(0xFF30D158),
      rules: [
        'Host sets up items, starting balances, and Winner Pays vs. Everyone Pays mode.',
        'Tap to raise the bid — each new bid resets the 5-second countdown.',
        'When 5 seconds pass with no new bid, the highest bidder wins the item!',
      ],
    ),
    GameInfo(
      id: 'doodle_rush',
      title: 'Doodle Rush',
      tagline: 'Draw live on LAN while friends race to guess the word!',
      category: GameCategory.party,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 12,
      icon: CupertinoIcons.paintbrush_fill,
      accent: Color(0xFFFF9500),
      rules: [
        'Each round, the Artist picks 1 of 3 secret words and draws it live for 80 seconds.',
        'Guessers see masked letters (_ _ _) with automatic letter hints at 45s and 20s.',
        'Faster correct guesses earn more points (plus Close! hints); the Artist scores for each player who guesses!',
      ],
    ),
    GameInfo(
      id: 'sketch_chain',
      title: 'Sketch Chain',
      tagline: 'Write a wild sentence, draw it, guess it — watch the chain derail!',
      category: GameCategory.party,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 12,
      icon: CupertinoIcons.scribble,
      accent: Color(0xFFFF2D55),
      rules: [
        'Every player starts a secret chain by writing a bizarre sentence.',
        'Chains rotate around the room: alternate between drawing the previous sentence (50s) and guessing the previous drawing (30s).',
        'At the end, step through every chain to see how each original sentence mutated!',
      ],
    ),
    GameInfo(
      id: 'cut_and_continue',
      title: 'Cut & Continue',
      tagline: 'Sentences get cut off mid-thought — add your twist and see what it becomes!',
      category: GameCategory.party,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 14,
      durationMins: 10,
      icon: CupertinoIcons.scissors,
      accent: Color(0xFF32ADE6),
      rules: [
        'Everyone writes an opening sentence on their phone.',
        'Each round, the app cuts off the sentence at a natural cliffhanger and passes only the tail snippet to the next player to continue.',
        'At the end, see who wrote each piece and how every sentence transformed from start to finish!',
      ],
    ),

    // ==================== GAME NIGHT CLASSICS (10) ====================
    GameInfo(
      id: 'tilt_it',
      title: 'Tilt It',
      tagline: 'Heads-Up forehead guessing with live motion tilt.',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 14,
      durationMins: 5,
      icon: CupertinoIcons.device_phone_landscape,
      accent: Color(0xFF0A84FF),
      featured: true,
      rules: [
        'Pick a deck, hold the phone to your forehead facing the group.',
        'Friends shout clues without saying the word on screen.',
        'Tilt DOWN when you guess it right (green) or UP to skip (amber) — tap buttons work too!',
      ],
    ),
    GameInfo(
      id: 'charades',
      title: 'Charades',
      tagline: 'No talking! Act out the word before time runs out.',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.person_fill,
      accent: Color(0xFFBF5AF2),
      rules: [
        'One player acts while the group guesses; no talking, sounds, or spelling.',
        'Each actor gets 60 seconds to score as many words as possible.',
        'Tap Got It for a point or Skip for another word; then pass the phone to the next player.',
      ],
    ),
    GameInfo(
      id: 'who_am_i',
      title: 'Who Am I?',
      tagline: 'Deduce your hidden identity using only yes/no questions.',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.question_circle_fill,
      accent: Color(0xFF40C8E0),
      rules: [
        'Everyone gets a secret famous person, character, or creature pinned to them.',
        'On LAN: you see everyone else’s identity EXCEPT your own!',
        'Ask yes/no questions on your turn until you guess who you are!',
      ],
    ),
    GameInfo(
      id: 'wrong_answers_only',
      title: 'Wrong Answers Only',
      tagline: 'Say the dumbest wrong answer — the truth loses!',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 6,
      icon: CupertinoIcons.xmark_circle_fill,
      accent: Color(0xFFFF453A),
      rules: [
        'A simple question flashes with a tight countdown.',
        'Blurt out any hilariously WRONG answer before time hits zero.',
        'Accidentally say the real answer or freeze? You lose a point!',
      ],
    ),
    GameInfo(
      id: 'ten_tangle',
      title: 'Ten Tangle',
      tagline: 'Act out a scenario at your secret 1–10 intensity level.',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 10,
      durationMins: 10,
      icon: CupertinoIcons.slider_horizontal_3,
      accent: Color(0xFFFF9F0A),
      rules: [
        'One player is the Guesser and reads out a hilarious scenario.',
        'Every other player gets a secret number from 1 (worst) to 10 (perfect).',
        'Perform or answer at your secret intensity — the Guesser must match each player to their exact number!',
      ],
    ),
    GameInfo(
      id: 'comedy_god',
      title: 'Comedy God',
      tagline: 'Write punchlines on your phone. Vote the funniest!',
      category: GameCategory.classics,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.smiley_fill,
      accent: Color(0xFFFFD60A),
      featured: true,
      rules: [
        'LAN Multiplayer: everyone joins on their own phone using the room code shown in the lobby.',
        'Every player secretly writes their funniest punchline to the round prompt.',
        'All answers appear anonymously — vote for your favorite laugh to crown the Comedy God!',
      ],
    ),
    GameInfo(
      id: 'fast_money',
      title: 'Fast Money',
      tagline: 'Two contestants. Five survey questions. 200 points to win.',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 2,
      durationMins: 6,
      icon: CupertinoIcons.timer_fill,
      accent: Color(0xFF30D158),
      rules: [
        'Contestant 1 answers five survey questions in 20 seconds.',
        'Contestant 2 answers the same questions in 25 seconds without repeating an answer.',
        'Each answer scores its survey points. Combine both scores and reach 200 to win!',
      ],
    ),
    GameInfo(
      id: 'go_big',
      title: 'Go Big',
      tagline: 'Give the BIGGEST answer for the prompt — biggest wins!',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 8,
      icon: CupertinoIcons.arrow_up_circle_fill,
      accent: Color(0xFF5E5CE6),
      rules: [
        'A Go Big prompt appears asking for the largest, heaviest, fastest, or boldest answer.',
        'Everyone submits their answer, then the table votes on whose answer is the BIGGEST!',
      ],
    ),
    GameInfo(
      id: 'fake_story',
      title: 'Fake Story',
      tagline: 'Spin a wild story from your secret Truth or Lie card.',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.book_fill,
      accent: Color(0xFFBF5AF2),
      rules: [
        'Each round, a spotlight storyteller secretly receives a REAL story prompt or a LIE assignment.',
        'Tell the story aloud, handle rapid cross-examination, then everyone votes TRUTH or LIE!',
      ],
    ),
    GameInfo(
      id: 'dont_say_same',
      title: 'Don’t Say The Same',
      tagline: 'Give a unique answer — match anyone and you score zero!',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 14,
      durationMins: 8,
      icon: CupertinoIcons.nosign,
      accent: Color(0xFFFF453A),
      rules: [
        'A category prompt appears and every player secretly locks in an answer.',
        'If two or more players write the same answer, they cancel out and score 0; unique answers earn +1 pt!',
      ],
    ),
    GameInfo(
      id: 'tabuu',
      title: 'Tabuu',
      tagline: 'Describe the word without saying any of the 4 forbidden words!',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 3,
      maxPlayers: 14,
      durationMins: 10,
      icon: CupertinoIcons.speaker_slash_fill,
      accent: Color(0xFFFF375F),
      rules: [
        'Give fast clues to get your friends to guess the target word in 60 seconds.',
        'If you say any of the 4 forbidden words, opponents hit the Buzzer (-1 pt)!',
      ],
    ),
    GameInfo(
      id: 'activity',
      title: 'Activity',
      tagline: 'Rotate between Describe, Act It Out, and One-Word Clue!',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 3,
      maxPlayers: 14,
      durationMins: 12,
      icon: CupertinoIcons.hare_fill,
      accent: Color(0xFF32ADE6),
      rules: [
        'Peek at your secret word and whether you must Describe it, Act It Out, or give a One-Word Clue.',
        'Beat the 60-second timer to earn 3, 4, or 5 points!',
      ],
    ),
    GameInfo(
      id: 'twit',
      title: 'Twit',
      tagline: 'Lock in your best numerical estimate — closest wins!',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 14,
      durationMins: 8,
      icon: CupertinoIcons.number_circle_fill,
      accent: Color(0xFF64D2FF),
      rules: [
        'A surprising numerical trivia question appears.',
        'Everyone locks in a number guess — the player closest to the real answer scores +2 points!',
      ],
    ),
    GameInfo(
      id: 'mirror_mirror',
      title: 'Mirror Mirror',
      tagline: 'Fast imitation & copycat rounds with live timer gear.',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 14,
      durationMins: 6,
      icon: CupertinoIcons.square_split_2x1_fill,
      accent: Color(0xFF63E6E2),
      rules: [
        'A pose, voice, or emotion prompt appears with a live countdown.',
        'The leader performs it; everyone mirrors it in real time or tries to top it!',
        'Tap the gear icon mid-game to change round time or switch categories on the fly.',
      ],
    ),
    GameInfo(
      id: 'steady_hands',
      title: 'Steady Hands',
      tagline: 'Hold the phone flat for 60s without shaking while friends distract you!',
      category: GameCategory.classics,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 14,
      durationMins: 6,
      icon: CupertinoIcons.hand_raised_fill,
      accent: Color(0xFF64D2FF),
      rules: [
        'Pick Easy, Normal, or Hard sensitivity and hold the phone flat in one hand.',
        'Your motion sensor tracks shaking — everyone tries to make you laugh without touching!',
        'Longest time lasted (up to 60.0s) wins!',
      ],
    ),
    GameInfo(
      id: 'unique_answers',
      title: 'Unique Answers',
      tagline: 'List as many answers as you can — duplicates cancel out!',
      category: GameCategory.classics,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 14,
      durationMins: 10,
      icon: CupertinoIcons.sparkles,
      accent: Color(0xFFFF375F),
      rules: [
        'Everyone sees the same category + starting letter and races the 30–60s timer.',
        'Duplicates (ignoring case & plurals, plus host near-match toggles) score 0.',
        'Every unique answer only you wrote scores +2 points!',
      ],
    ),
    GameInfo(
      id: 'onu',
      title: 'Clash!',
      tagline: 'LAN card shedding — match colors, Skip, Reverse, +2 & Wild +4!',
      category: GameCategory.classics,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 2,
      maxPlayers: 10,
      durationMins: 12,
      icon: CupertinoIcons.rectangle_stack_fill,
      accent: Color(0xFFFF3B30),
      rules: [
        'Each player is dealt 7 secret cards over LAN; match the top card by color, number, or symbol.',
        'Action cards: Skip, Reverse (acts as Skip in 2-player), Draw Two (+2), Wild, and Wild Draw Four (+4).',
        'Call Clash! when down to 1–2 cards — if another player catches you at 1 card first, draw +2 penalty cards!',
      ],
    ),
    GameInfo(
      id: 'street_deal',
      title: 'Street Deal',
      tagline: 'Collect 3 complete city districts, charge rent & steal sets!',
      category: GameCategory.classics,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 2,
      maxPlayers: 5,
      durationMins: 15,
      icon: CupertinoIcons.building_2_fill,
      accent: Color(0xFF30D158),
      rules: [
        'Draw 2 cards (5 if empty) and play up to 3 cards per turn: Bank Cash/Actions, place Properties, or play Action cards.',
        'Charge rent, steal properties (Sneak Grab), swap (Swap Deal), or steal a complete set (Hostile Takeover).',
        'Defend with Block! out of turn, and be first to complete 3 different property districts to win!',
      ],
    ),

    // ==================== DATE NIGHT & TALK (5) ====================
    GameInfo(
      id: 'qupid',
      title: 'Qupid',
      tagline: 'Intimate, playful & deep questions made for couples.',
      category: GameCategory.couples,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 2,
      durationMins: 15,
      icon: CupertinoIcons.heart_fill,
      accent: Color(0xFFFF375F),
      isAdultOption: true,
      rules: [
        'Choose your vibe: Warm Up, Playful, Deep Dive, Future, or Spicy.',
        'Take turns answering thoughtfully — bookmark favorites to revisit later.',
        'Family Safe mode automatically hides spicy prompts.',
      ],
    ),
    GameInfo(
      id: 'questions_for_love',
      title: 'Questions for Love',
      tagline: 'Thoughtful prompts to spark warmth and closeness.',
      category: GameCategory.couples,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 2,
      durationMins: 12,
      icon: CupertinoIcons.suit_heart_fill,
      accent: Color(0xFFFF6482),
      rules: [
        'Draw heartfelt conversation cards designed for dates, road trips, or cozy nights.',
        'No timer, no score — just honest answers and follow-up questions.',
      ],
    ),
    GameInfo(
      id: 'a_or_b',
      title: 'A or B',
      tagline: 'Rapid binary picks — see how often you match!',
      category: GameCategory.couples,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 5,
      icon: CupertinoIcons.square_grid_2x2_fill,
      accent: Color(0xFFBF5AF2),
      rules: [
        'Choose quickly between Option A and Option B.',
        'On LAN: both players lock in secretly, then reveal if you MATCHED with a live compatibility %!',
      ],
    ),
    GameInfo(
      id: 'torment_of_choice',
      title: 'Torment of Choice',
      tagline: 'Painfully hard dilemmas that divide the entire table.',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 16,
      durationMins: 8,
      icon: CupertinoIcons.bolt_circle_fill,
      accent: Color(0xFF5E5CE6),
      rules: [
        'Face brutal moral, life, and weirdness dilemmas with no easy answer.',
        'Defend your pick aloud and see how the group splits!',
      ],
    ),
    GameInfo(
      id: 'discussion_starter',
      title: 'Discussion Starter',
      tagline: 'Clever icebreakers for road trips, dinners & family nights.',
      category: GameCategory.couples,
      mode: PlayModeSupport.passAndPlay,
      minPlayers: 2,
      maxPlayers: 20,
      durationMins: 12,
      icon: CupertinoIcons.chat_bubble_2_fill,
      accent: Color(0xFF40C8E0),
      rules: [
        'Pass the phone or read a card aloud to kick off great debates and stories.',
        'Includes Funny, Deep, Hot Takes, and Nostalgia prompts.',
      ],
    ),
  ];

  static GameInfo byId(String id) =>
      all.firstWhere((g) => g.id == id, orElse: () => all.first);

  static GameInfo? maybeById(String id) {
    for (final g in all) {
      if (g.id == id) return g;
    }
    return null;
  }

  static List<GameInfo> byCategory(GameCategory cat) =>
      all.where((g) => g.category == cat).toList();

  static List<GameInfo> get featured => all.where((g) => g.featured).toList();

  static const Map<String, String> _searchAliases = {
    'impostor': 'imposter sus bluff word timer',
    'werewolf': 'mafia villager seer doctor night',
    'spy': 'spyfall location detective',
    'murder': 'whodunit wink detective killer',
    'fake_it': 'fibbage bluff fake answer',
    'fact_impostor': 'trivia lie fake fact',
    'tabuu': 'taboo forbidden buzzer word',
    'on_a_scale': 'wavelength spectrum psychic slider',
    'secret_suitcase': 'green glass door riddle rule',
    'reverse_singing': 'mic microphone audio voice backwards sing',
    'steady_hands': 'motion sensor accelerometer shake still',
    'how_long_can_you_go': 'auction bid money prize',
    'majority_rules': 'poll vote crowd',
    'know_your_friend': 'ranking order guess friend',
    'who_wrote_that': 'anonymous author guess quote',
    'unique_answers': 'scattergories letter category',
    'onu': 'clash uno card deck draw four wild skip reverse',
    'doodle_rush': 'skribbl pictionary draw guess sketch artist',
    'sketch_chain': 'gartic phone telephone pictionary draw guess chain',
    'cut_and_continue': 'sentence relay story cutoff cliffhanger continue write',
    'street_deal': 'monopoly deal property rent steal takeover bank',
    'twit': 'trivia number estimate closest',
    'charades': 'act mime shutter',
    'activity': 'act describe clue shutter',
    'dont_say_same': 'jinx match same',
    'go_big': 'biggest judge debate',
    'chosen_one': 'most likely vote crown',
    'tilt_it': 'heads up forehead accelerometer',
    'hot_bomb': 'pass the bomb timer',
    'hot_bomb_duel': '2 player split screen duel',
    'fast_money': 'family feud survey',
    'torment_of_choice': 'would you rather dilemma',
    'couple_quiz': 'date love partner compatibility',
  };

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  static int _editDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        var m = del < ins ? del : ins;
        if (sub < m) m = sub;
        curr[j] = m;
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }

  static bool _isSubsequence(String needle, String haystack) {
    var ni = 0;
    for (var hi = 0; hi < haystack.length && ni < needle.length; hi++) {
      if (haystack.codeUnitAt(hi) == needle.codeUnitAt(ni)) ni++;
    }
    return ni == needle.length;
  }

  static List<GameInfo> search(List<GameInfo> games, String rawQuery) {
    final q = _norm(rawQuery);
    if (q.isEmpty) return games;
    final tokens = q.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return games;

    final scored = <(GameInfo game, int score, int index)>[];
    for (var i = 0; i < games.length; i++) {
      final g = games[i];
      final title = _norm(g.title);
      final titleWords = title.split(' ');
      final tagline = _norm(g.tagline);
      final aliases = _norm(_searchAliases[g.id] ?? '');
      final aliasWords = aliases.isEmpty ? const <String>[] : aliases.split(' ');
      final meta = _norm(
        '${g.id.replaceAll('_', ' ')} ${g.category.title} ${g.category.shortTitle} '
        '${g.mode.label} ${g.minPlayers} ${g.maxPlayers} players ${g.durationMins} min',
      );
      final rules = _norm(g.rules.join(' '));

      var score = 0;
      if (title == q) {
        score += 1000;
      } else if (title.startsWith(q)) {
        score += 600;
      } else if (titleWords.any((w) => w.startsWith(q))) {
        score += 420;
      } else if (title.contains(q)) {
        score += 320;
      }

      if (aliases.contains(q)) score += 160;
      if (tagline.contains(q)) score += 120;
      if (meta.contains(q)) score += 80;
      if (rules.contains(q)) score += 60;

      var allTokensMatched = true;
      for (final tok in tokens) {
        var tokScore = 0;
        if (titleWords.any((w) => w == tok)) {
          tokScore = 140;
        } else if (titleWords.any((w) => w.startsWith(tok))) {
          tokScore = 110;
        } else if (title.contains(tok)) {
          tokScore = 85;
        } else if (aliases.contains(tok)) {
          tokScore = 65;
        } else if (tagline.contains(tok)) {
          tokScore = 50;
        } else if (meta.contains(tok)) {
          tokScore = 40;
        } else if (rules.contains(tok)) {
          tokScore = 25;
        } else {
          final maxDist = tok.length <= 2 ? 0 : (tok.length <= 5 ? 1 : 2);
          if (maxDist > 0) {
            var bestDist = maxDist + 1;
            for (final w in titleWords) {
              if ((w.length - tok.length).abs() <= maxDist) {
                final d = _editDistance(tok, w);
                if (d < bestDist) bestDist = d;
              }
            }
            if (bestDist <= maxDist) {
              tokScore = 70 - bestDist * 20;
            } else {
              for (final w in aliasWords) {
                if ((w.length - tok.length).abs() <= maxDist) {
                  final d = _editDistance(tok, w);
                  if (d < bestDist) bestDist = d;
                }
              }
              if (bestDist <= maxDist) {
                tokScore = 50 - bestDist * 15;
              }
            }
          }
          if (tokScore == 0 && tokens.length == 1 && tok.length >= 3) {
            final initials = titleWords.map((w) => w[0]).join();
            if (initials.startsWith(tok)) {
              tokScore = 60;
            } else if (_isSubsequence(tok, title.replaceAll(' ', ''))) {
              tokScore = 25;
            }
          }
        }

        if (tokScore == 0) {
          allTokensMatched = false;
          break;
        }
        score += tokScore;
      }

      if (allTokensMatched) {
        scored.add((g, score, i));
      }
    }

    scored.sort((a, b) {
      final cmp = b.$2.compareTo(a.$2);
      return cmp != 0 ? cmp : a.$3.compareTo(b.$3);
    });
    return scored.map((e) => e.$1).toList();
  }
}
