import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_couples.dart';
import '../../data/prompts_party.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

/// Handles all deck / prompt / voting games:
/// - truth_or_dare, never_have_i_ever, most_likely, would_you_rather,
///   share_or_shot, torment_of_choice, discussion_starter,
///   qupid, questions_for_love, a_or_b
class PromptDeckGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final LanSession? lanSession;

  const PromptDeckGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.onUpdatePrefs,
    this.lanSession,
  });

  @override
  State<PromptDeckGameScreen> createState() => _PromptDeckGameScreenState();
}

class _PromptDeckGameScreenState extends State<PromptDeckGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _turnIdx = 0;
  int _cardNumber = 1;
  String _qupidDeck = 'Warm Up';
  String _todType = 'Truth'; // Truth or Dare
  String _promptText = '';
  String _optionA = '';
  String _optionB = '';
  Map<String, String> _lanVotes = {}; // playerId -> 'A'/'B'/playerId/'YES'/'NO'
  bool _revealed = false;
  int _aOrBMatches = 0;
  int _aOrBTotal = 0;

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;
  String get id => widget.game.id;

  bool get isBinaryVote =>
      id == 'would_you_rather' || id == 'a_or_b' || id == 'torment_of_choice';
  bool get isPlayerVote => id == 'most_likely';
  bool get isNhie => id == 'never_have_i_ever';

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith(lives: 5)).toList();
    if (isLan) {
      widget.lanSession!.addListener(_onLan);
      widget.lanSession!.onGameReplayed = _onReplay;
      widget.lanSession!.onRoomEnded = (_) {
        if (mounted) Navigator.of(context).pop();
      };
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _onClientAction;
        _drawCard();
      }
    } else {
      _drawCard();
    }
  }

  @override
  void dispose() {
    if (isLan) {
      widget.lanSession!.removeListener(_onLan);
      if (widget.lanSession!.onGameReplayed == _onReplay) {
        widget.lanSession!.onGameReplayed = null;
      }
    }
    super.dispose();
  }

  void _onLan() {
    if (mounted && !isHost) setState(() => _players = widget.lanSession!.players);
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
        p.lives = 5;
      }
      _cardNumber = 1;
      _aOrBMatches = 0;
      _aOrBTotal = 0;
      _drawCard();
    }
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'vote' && !_revealed) {
      _lanVotes[pid] = payload['choice']?.toString() ?? '';
      if (_lanVotes.length >= _players.length) {
        _revealLanVotes();
      } else {
        _syncLan();
      }
    }
  }

  void _revealLanVotes() {
    _revealed = true;
    if (isNhie) {
      for (final e in _lanVotes.entries) {
        if (e.value == 'YES') {
          final p = _players.firstWhere((x) => x.id == e.key);
          p.lives = (p.lives - 1).clamp(0, 5);
        }
      }
    } else if (isPlayerVote) {
      final counts = <String, int>{};
      for (final v in _lanVotes.values) {
        counts[v] = (counts[v] ?? 0) + 1;
      }
      String? top;
      var best = -1;
      for (final e in counts.entries) {
        if (e.value > best) {
          best = e.value;
          top = e.key;
        }
      }
      if (top != null) {
        _players.firstWhere((p) => p.id == top).score += 1;
      }
    } else if (id == 'a_or_b') {
      _aOrBTotal++;
      if (_lanVotes.values.toSet().length == 1 && _lanVotes.isNotEmpty) {
        _aOrBMatches++;
      }
    }
    _syncLan();
    setState(() {});
  }

  void _drawCard({String? forceTod}) {
    _lanVotes = {};
    _revealed = false;
    final safe = widget.prefs.familySafe;

    if (id == 'truth_or_dare') {
      _todType = forceTod ?? _todType;
      final list = widget.prefs.resolveWords(
        'truth_or_dare',
        _todType == 'Truth'
            ? [
                ...PartyData.truthsFamily,
                if (!safe) ...PartyData.truthsSpicy,
              ]
            : [
                ...PartyData.daresFamily,
                if (!safe) ...PartyData.daresSpicy,
              ],
      );
      _promptText = list[_rng.nextInt(list.length)];
    } else if (id == 'never_have_i_ever') {
      final list = widget.prefs.resolveWords('never_have_i_ever', [
        ...PartyData.neverHaveIEverFamily,
        if (!safe) ...PartyData.neverHaveIEverSpicy,
      ]);
      _promptText = list[_rng.nextInt(list.length)];
    } else if (id == 'most_likely') {
      final list = widget.prefs.resolveWords('most_likely', PartyData.mostLikely);
      _promptText = list[_rng.nextInt(list.length)];
    } else if (id == 'would_you_rather') {
      final p = PartyData.wouldYouRather[_rng.nextInt(PartyData.wouldYouRather.length)];
      _optionA = p.a;
      _optionB = p.b;
    } else if (id == 'torment_of_choice') {
      final p = CouplesData.tormentOfChoice[_rng.nextInt(CouplesData.tormentOfChoice.length)];
      _optionA = p.a;
      _optionB = p.b;
    } else if (id == 'a_or_b') {
      final p = CouplesData.aOrB[_rng.nextInt(CouplesData.aOrB.length)];
      _optionA = p.a;
      _optionB = p.b;
    } else if (id == 'share_or_shot') {
      final list = widget.prefs.resolveWords('share_or_shot', [
        ...PartyData.shareOrShotFamily,
        if (!safe) ...PartyData.shareOrShotSpicy,
      ]);
      _promptText = list[_rng.nextInt(list.length)];
    } else if (id == 'qupid') {
      final deck = CouplesData.qupidDecks[_qupidDeck] ?? CouplesData.qupidDecks['Warm Up']!;
      _promptText = deck[_rng.nextInt(deck.length)];
    } else if (id == 'questions_for_love') {
      final list = widget.prefs
          .resolveWords('questions_for_love', CouplesData.questionsForLove);
      _promptText = list[_rng.nextInt(list.length)];
    } else if (id == 'discussion_starter') {
      final list = widget.prefs
          .resolveWords('discussion_starter', CouplesData.discussionStarters);
      _promptText = list[_rng.nextInt(list.length)];
    }

    if (isLan) _syncLan();
    setState(() {});
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    widget.lanSession!.pushState(
      {
        'turnIdx': _turnIdx,
        'cardNumber': _cardNumber,
        'todType': _todType,
        'promptText': _promptText,
        'optionA': _optionA,
        'optionB': _optionB,
        'votes': _lanVotes,
        'revealed': _revealed,
        'aOrBMatches': _aOrBMatches,
        'aOrBTotal': _aOrBTotal,
      },
      updatedPlayers: _players,
    );
  }

  void _nextTurn() {
    _cardNumber++;
    _turnIdx = (_turnIdx + 1) % _players.length;
    _drawCard();
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final turnIdx = pub != null ? ((pub['turnIdx'] as num?)?.toInt() ?? 0) : _turnIdx;
    final cardNum = pub != null ? ((pub['cardNumber'] as num?)?.toInt() ?? 1) : _cardNumber;
    final promptText = pub != null ? (pub['promptText']?.toString() ?? '') : _promptText;
    final optA = pub != null ? (pub['optionA']?.toString() ?? '') : _optionA;
    final optB = pub != null ? (pub['optionB']?.toString() ?? '') : _optionB;
    final revealed = pub != null ? (pub['revealed'] == true) : _revealed;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _lanVotes;
    final activePlayer = _players[turnIdx % _players.length];

    final titleDisplay = id == 'share_or_shot' && widget.prefs.familySafe
        ? 'Share or Sip'
        : widget.game.title;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: titleDisplay,
              subtitle: 'Card #$cardNum',
              accent: widget.game.accent,
              onClose: () async {
                if (isLan) await widget.lanSession!.leaveOrClose();
                if (context.mounted) Navigator.of(context).pop();
              },
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (id == 'qupid') ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final deck in CouplesData.qupidDecks.keys)
                            if (!widget.prefs.familySafe || deck != 'Spicy')
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() => _qupidDeck = deck);
                                    _drawCard();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _qupidDeck == deck
                                          ? widget.game.accent
                                          : LokalTheme.chip(context),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      deck,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: _qupidDeck == deck
                                            ? CupertinoColors.white
                                            : primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (id == 'truth_or_dare') ...[
                    GlassSegmentedControl(
                      segments: const [
                        GlassSegment(label: 'Truth'),
                        GlassSegment(label: 'Dare'),
                      ],
                      selectedIndex:
                          (pub != null ? pub['todType']?.toString() : _todType) == 'Dare' ? 1 : 0,
                      onSegmentSelected: isHost
                          ? (idx) => _drawCard(forceTod: idx == 0 ? 'Truth' : 'Dare')
                          : (_) {},
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (id == 'truth_or_dare' || id == 'share_or_shot') ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PlayerAvatar(player: activePlayer, size: 32),
                        const SizedBox(width: 8),
                        Text(
                          '${activePlayer.name}’s Turn',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: widget.game.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (isBinaryVote) ...[
                    _binaryCard(optA, 'A', votes, revealed, primary, secondary, card, border),
                    const SizedBox(height: 12),
                    _binaryCard(optB, 'B', votes, revealed, primary, secondary, card, border),
                    if (id == 'a_or_b' && isLan) ...[
                      const SizedBox(height: 14),
                      Builder(builder: (_) {
                        final matches = pub != null
                            ? ((pub['aOrBMatches'] as num?)?.toInt() ?? 0)
                            : _aOrBMatches;
                        final total = pub != null
                            ? ((pub['aOrBTotal'] as num?)?.toInt() ?? 0)
                            : _aOrBTotal;
                        final pct = total == 0 ? 0 : ((matches / total) * 100).round();
                        return Text(
                          'Group Match Rate: $pct% ($matches/$total)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600, color: widget.game.accent),
                        );
                      }),
                    ],
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                            color: widget.game.accent.withValues(alpha: 0.4), width: 1.1),
                      ),
                      child: Column(
                        children: [
                          Icon(widget.game.icon, size: 36, color: widget.game.accent),
                          const SizedBox(height: 16),
                          Text(
                            promptText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // NHIE 5-finger lives or LAN voting
                  if (isNhie) ...[
                    if (isLan && !revealed) ...[
                      Row(
                        children: [
                          Expanded(
                            child: GlassButton.custom(
                              onTap: () => _sendVote('YES'),
                              height: 50,
                              shape: LokalTheme.btnShape,
                              style: GlassButtonStyle.filled,
                              tintColor: LokalTheme.red,
                              child: const Text('I Have (-1 Life)',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: LokalTheme.red)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GlassButton.custom(
                              onTap: () => _sendVote('NO'),
                              height: 50,
                              shape: LokalTheme.btnShape,
                              style: GlassButtonStyle.filled,
                              tintColor: LokalTheme.green,
                              child: const Text('Never!',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: LokalTheme.green)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    GlassGroupedSection(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      margin: EdgeInsets.zero,
                      children: [
                        for (final p in _players)
                          GlassListTile(
                            onTap: !isLan
                                ? () => setState(() {
                                      p.lives = (p.lives - 1).clamp(0, 5);
                                    })
                                : null,
                            leading: PlayerAvatar(player: p, size: 34),
                            title: Text(p.name, style: TextStyle(color: primary)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var l = 0; l < 5; l++)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 3),
                                    child: Icon(
                                      l < p.lives
                                          ? CupertinoIcons.circle_fill
                                          : CupertinoIcons.circle,
                                      size: 12,
                                      color: l < p.lives
                                          ? widget.game.accent
                                          : secondary.withValues(alpha: 0.4),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],

                  // Who's Most Likely voting
                  if (isPlayerVote) ...[
                    GlassGroupedSection(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      margin: EdgeInsets.zero,
                      children: [
                        for (final p in _players)
                          GlassListTile(
                            onTap: () {
                              if (isLan) {
                                _sendVote(p.id);
                              } else {
                                setState(() => p.score += 1);
                                _nextTurn();
                              }
                            },
                            leading: PlayerAvatar(player: p, size: 34),
                            title: Text(p.name, style: TextStyle(color: primary)),
                            trailing: Text(
                              revealed
                                  ? '${votes.values.where((v) => v == p.id).length} votes'
                                  : '${p.score} pts',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: widget.game.accent),
                            ),
                          ),
                      ],
                    ),
                  ],

                  if (id == 'truth_or_dare' || id == 'share_or_shot') ...[
                    Row(
                      children: [
                        Expanded(
                          child: GlassButton.custom(
                            enabled: isHost,
                            onTap: isHost ? _nextTurn : () {},
                            height: 50,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.filled,
                            tintColor: LokalTheme.orange,
                            child: Text(
                              id == 'share_or_shot'
                                  ? (widget.prefs.familySafe ? 'Take Sip' : 'Take Shot')
                                  : 'Skip',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, color: LokalTheme.orange),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassButton.custom(
                            enabled: isHost,
                            onTap: isHost
                                ? () {
                                    activePlayer.score += 1;
                                    _nextTurn();
                                  }
                                : () {},
                            height: 50,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: widget.game.accent,
                            child: const Text('Completed (+1)',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, color: CupertinoColors.white)),
                          ),
                        ),
                      ],
                    ),
                  ] else if (isHost) ...[
                    const SizedBox(height: 16),
                    GlassButton.custom(
                      onTap: isLan && !revealed && (isBinaryVote || isPlayerVote || isNhie)
                          ? _revealLanVotes
                          : _nextTurn,
                      width: double.infinity,
                      height: 52,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: widget.game.accent,
                      child: Text(
                        isLan && !revealed && (isBinaryVote || isPlayerVote || isNhie)
                            ? 'Reveal Votes'
                            : 'Next Card',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600, color: CupertinoColors.white),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendVote(String choice) {
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    if (isHost) {
      _onClientAction(widget.prefs.deviceId, 'vote', {'choice': choice});
      setState(() {});
    } else {
      widget.lanSession!.sendAction('vote', {'choice': choice});
      setState(() => _lanVotes[widget.prefs.deviceId] = choice);
    }
  }

  Widget _binaryCard(
    String text,
    String keyChoice,
    Map<String, dynamic> votes,
    bool revealed,
    Color primary,
    Color secondary,
    Color card,
    Color border,
  ) {
    final total = votes.length;
    final count = votes.values.where((v) => v == keyChoice).length;
    final pct = total == 0 ? 0 : ((count / total) * 100).round();
    final myPick = isLan && votes[widget.prefs.deviceId] == keyChoice;

    return GestureDetector(
      onTap: isLan
          ? () => _sendVote(keyChoice)
          : () {
              if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
              _nextTurn();
            },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: myPick ? widget.game.accent.withValues(alpha: 0.18) : card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: myPick ? widget.game.accent : border,
            width: myPick ? 1.5 : 0.8,
          ),
        ),
        child: Column(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: primary),
            ),
            if (isLan && revealed) ...[
              const SizedBox(height: 10),
              Text('$pct% ($count)',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: widget.game.accent)),
            ],
          ],
        ),
      ),
    );
  }
}
