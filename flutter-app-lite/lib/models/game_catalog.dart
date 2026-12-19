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
      tagline: 'One player receives a subtly twisted fake fact.',
      category: GameCategory.deduction,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 8,
      icon: CupertinoIcons.lightbulb_fill,
      accent: Color(0xFFFF9F0A),
      rules: [
        'Most players receive the exact same real trivia fact; the Fact Impostor gets an altered fake version.',
        'Take turns reacting, discussing, or explaining your fact without reading it word-for-word.',
        'Vote on who received the fake fact before the reveal!',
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
      tagline: 'Pack, declare, bluff — or shout "Open It!"',
      category: GameCategory.party,
      mode: PlayModeSupport.both,
      minPlayers: 3,
      maxPlayers: 10,
      durationMins: 10,
      icon: CupertinoIcons.briefcase_fill,
      accent: Color(0xFFFF9F0A),
      rules: [
        'Each player receives a secret suitcase item (with a real value from 1 to 10, or Contraband).',
        'Claim what you packed to the next player — tell the truth or bluff wildly!',
        'They can TRUST you (+1 each) or OPEN IT. Catch a bluff for +2; wrong call gives the bluffer +2!',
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
      tagline: 'Push your luck naming items — duplicates get flagged!',
      category: GameCategory.classics,
      mode: PlayModeSupport.both,
      minPlayers: 2,
      maxPlayers: 12,
      durationMins: 8,
      icon: CupertinoIcons.arrow_up_circle_fill,
      accent: Color(0xFF5E5CE6),
      rules: [
        'Type or log answers fitting the bold category to stack a huge streak multiplier.',
        'Built-in duplicate checker immediately alerts if an item was already submitted!',
        'Bank your streak safely or push higher — miss/duplicate and lose the unbanked streak!',
      ],
    ),
    GameInfo(
      id: 'fake_story',
      title: 'Fake Story',
      tagline: 'Spin a wild story from your secret Truth or Lie card.',
      category: GameCategory.classics,
      mode: PlayModeSupport.lanOnly,
      minPlayers: 3,
      maxPlayers: 12,
      durationMins: 10,
      icon: CupertinoIcons.book_fill,
      accent: Color(0xFFBF5AF2),
      rules: [
        'LAN Multiplayer: everyone joins on their own phone using the room code shown in the lobby.',
        'Each round, a spotlight storyteller secretly receives a REAL story prompt or a LIE assignment.',
        'Tell the story aloud, handle rapid cross-examination, then everyone votes TRUTH or LIE!',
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
      category: GameCategory.couples,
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

  static List<GameInfo> byCategory(GameCategory cat) =>
      all.where((g) => g.category == cat).toList();

  static List<GameInfo> get featured => all.where((g) => g.featured).toList();
}
