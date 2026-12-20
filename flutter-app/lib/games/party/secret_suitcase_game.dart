import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class _SuitcaseRule {
  final String rule;
  final String example;
  const _SuitcaseRule(this.rule, this.example);
}

class SecretSuitcaseGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const SecretSuitcaseGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<SecretSuitcaseGameScreen> createState() =>
      _SecretSuitcaseGameScreenState();
}

class _SecretSuitcaseGameScreenState extends State<SecretSuitcaseGameScreen> {
  final _rng = Random();
  final TextEditingController _itemCtrl = TextEditingController();
  late List<Player> _players;
  int _keeperIdx = 0;
  int _round = 1;
  int get _maxRounds => _players.length.clamp(3, 6);
  late _SuitcaseRule _rule;
  String _phase = 'peek'; // peek, play, reveal, end
  final List<Map<String, dynamic>> _testedItems = [];
  String _roundSummary = '';

  static const _rules = [
    _SuitcaseRule('Words with double letters (like Apple, Book, Coffee)', 'Coffee'),
    _SuitcaseRule('Things that are naturally red', 'Strawberry'),
    _SuitcaseRule('Words that start with the letter S', 'Sunglasses'),
    _SuitcaseRule('Things that are round or circular', 'Basketball'),
    _SuitcaseRule('Things you can wear', 'Jacket'),
    _SuitcaseRule('Animals', 'Penguin'),
    _SuitcaseRule('Things found in a kitchen', 'Toaster'),
    _SuitcaseRule('Things that have wheels', 'Bicycle'),
    _SuitcaseRule('Things smaller than a smartphone', 'Keychain'),
    _SuitcaseRule('Things that are cold or frozen', 'Iceberg'),
    _SuitcaseRule('Words that start with the same letter as your name', 'Starter'),
    _SuitcaseRule('Things made of wood or paper', 'Notebook'),
  ];

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    if (isLan) {
      widget.lanSession!.addListener(_onLan);
      widget.lanSession!.onGameReplayed = _onReplay;
      widget.lanSession!.onRoomEnded = (_) {
        if (mounted) Navigator.of(context).pop();
      };
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _onClientAction;
        _dealRule();
      }
    } else {
      _dealRule();
    }
  }

  @override
  void dispose() {
    _itemCtrl.dispose();
    if (isLan) {
      widget.lanSession!.removeListener(_onLan);
      if (widget.lanSession!.onGameReplayed == _onReplay) {
        widget.lanSession!.onGameReplayed = null;
      }
    }
    super.dispose();
  }

  void _onLan() {
    if (mounted && !isHost) {
      setState(() => _players = widget.lanSession!.players);
    }
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
      }
      _round = 1;
      _keeperIdx = 0;
      _dealRule();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    final keeperId = _players[_keeperIdx].id;
    if (pid != keeperId) return;
    if (action == 'test_item' && _phase == 'play') {
      final item = payload['item']?.toString().trim() ?? '';
      final fits = payload['fits'] == true;
      if (item.isEmpty) return;
      _testedItems.insert(0, {'item': item, 'fits': fits});
      _syncLan();
    } else if (action == 'solved' && _phase == 'play') {
      final winnerId = payload['winnerId']?.toString() ?? '';
      _markSolved(winnerId);
    }
  }

  void _dealRule() {
    _rule = _rules[_rng.nextInt(_rules.length)];
    _testedItems.clear();
    _testedItems.add({'item': _rule.example, 'fits': true});
    _roundSummary = '';
    _itemCtrl.clear();
    _phase = isLan ? 'play' : 'peek';
    if (isLan) {
      _syncLan();
    } else {
      setState(() {});
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final keeperId = _players[_keeperIdx].id;
    final priv = <String, Map<String, dynamic>>{
      keeperId: {'rule': _rule.rule},
    };
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'round': _round,
        'keeperIdx': _keeperIdx,
        'example': _rule.example,
        'testedItems': _testedItems,
        'revealedRule': _phase == 'reveal' ? _rule.rule : '',
        'summary': _roundSummary,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _addTestedItem(bool fits) {
    final item = _itemCtrl.text.trim();
    if (item.isEmpty) return;
    if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
    _itemCtrl.clear();
    if (isLan && !isHost) {
      widget.lanSession!
          .sendAction('test_item', {'item': item, 'fits': fits});
      return;
    }
    _testedItems.insert(0, {'item': item, 'fits': fits});
    if (isLan) _syncLan();
    setState(() {});
  }

  void _markSolved(String winnerId) {
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    if (winnerId.isEmpty) {
      _players[_keeperIdx].score += 2;
      _roundSummary =
          'Nobody cracked the rule! ${_players[_keeperIdx].name} gets +2 pts.';
    } else {
      final wIdx = _players.indexWhere((p) => p.id == winnerId);
      final name = wIdx >= 0 ? _players[wIdx].name : 'Someone';
      if (wIdx >= 0) _players[wIdx].score += 2;
      _roundSummary = '$name cracked the Secret Suitcase rule! (+2 pts)';
    }
    _phase = 'reveal';
    if (isLan) _syncLan();
    setState(() {});
  }

  Future<void> _pickSolver() async {
    final guessers =
        _players.where((p) => p.id != _players[_keeperIdx].id).toList();
    final winnerId = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Who cracked the Secret Rule?'),
        actions: [
          for (final p in guessers)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(ctx, p.id),
              child: Text(p.name),
            ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, ''),
            child: const Text('Nobody Guessed It'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (winnerId == null) return;
    if (isLan && !isHost) {
      widget.lanSession!.sendAction('solved', {'winnerId': winnerId});
    } else {
      _markSolved(winnerId);
    }
  }

  void _nextRound() {
    if (_round >= _maxRounds) {
      _phase = 'end';
      if (isLan) _syncLan();
      setState(() {});
    } else {
      _round++;
      _keeperIdx = (_keeperIdx + 1) % _players.length;
      _dealRule();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'play') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final keeperIdx = pub != null
        ? ((pub['keeperIdx'] as num?)?.toInt() ?? _keeperIdx)
        : _keeperIdx;
    final keeper = _players[keeperIdx % _players.length];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Secret Suitcase',
              subtitle: 'Round $round of $_maxRounds · Keeper: ${keeper.name}',
              accent: widget.game.accent,
              onClose: () async {
                if (isLan) await widget.lanSession!.leaveOrClose();
                if (context.mounted) Navigator.of(context).pop();
              },
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle,
                      size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: switch (phase) {
                'end' => GameEndView(
                    title: 'Suitcase Master!',
                    subtitle: 'Sharpest pattern detectives win.',
                    accent: widget.game.accent,
                    players: _players,
                    canReplay: isHost,
                    onReplay: () {
                      if (isLan) {
                        widget.lanSession!.triggerReplay();
                      } else {
                        _onReplay();
                      }
                    },
                    onExit: () async {
                      if (isLan) await widget.lanSession!.leaveOrClose();
                      if (mounted) Navigator.of(context).pop();
                    },
                  ),
                'peek' => PassDeviceCurtain(
                    player: keeper,
                    instruction:
                        'Swipe up & hold to memorize the Secret Suitcase rule',
                    accent: widget.game.accent,
                    nextButtonLabel: 'Start Packing Clues',
                    revealedContent: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'SECRET PATTERN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: widget.game.accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _rule.rule,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Starter clue: "${_rule.example} fits in my suitcase."',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: secondary),
                        ),
                      ],
                    ),
                    onDone: () => setState(() => _phase = 'play'),
                  ),
                'reveal' => _buildReveal(primary, secondary, card, border, pub),
                _ => _buildPlay(
                    primary, secondary, card, border, chip, keeper, pub),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlay(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Color chip,
    Player keeper,
    Map<String, dynamic>? pub,
  ) {
    final isKeeper = !isLan || keeper.id == widget.prefs.deviceId;
    final myRule = isLan
        ? (widget.lanSession!.privateState['rule']?.toString() ?? '')
        : _rule.rule;
    final items = pub != null
        ? ((pub['testedItems'] as List?)
                ?.whereType<Map>()
                .map((e) => e.cast<String, dynamic>())
                .toList() ??
            [])
        : _testedItems;
    final example =
        pub != null ? (pub['example']?.toString() ?? '') : _rule.example;

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                '"$example" fits in ${keeper.name}’s suitcase.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isLan && isKeeper
                    ? 'Your Secret Rule: $myRule'
                    : 'Ask: "Does [item] fit in your suitcase?" Try to crack the rule!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: isLan && isKeeper ? widget.game.accent : secondary,
                ),
              ),
            ],
          ),
        ),
        if (isKeeper) ...[
          const SizedBox(height: 14),
          CupertinoTextField(
            controller: _itemCtrl,
            placeholder: 'Log a guessed item (optional)…',
            style: TextStyle(color: primary),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GlassButton.custom(
                  onTap: () => _addTestedItem(true),
                  height: 46,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.filled,
                  tintColor: LokalTheme.green,
                  child: const Text('Fits (Yes)',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: LokalTheme.green)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassButton.custom(
                  onTap: () => _addTestedItem(false),
                  height: 46,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.filled,
                  tintColor: LokalTheme.red,
                  child: const Text('Doesn’t Fit',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: LokalTheme.red)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GlassButton.custom(
            onTap: _pickSolver,
            width: double.infinity,
            height: 50,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text(
              'Someone Cracked the Rule!',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          'TESTED ITEMS',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: secondary,
          ),
        ),
        const SizedBox(height: 8),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final entry in items)
              GlassListTile(
                leading: Icon(
                  entry['fits'] == true
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.xmark_circle_fill,
                  size: 18,
                  color: entry['fits'] == true
                      ? LokalTheme.green
                      : LokalTheme.red,
                ),
                title: Text(
                  entry['item']?.toString() ?? '',
                  style: TextStyle(color: primary, fontWeight: FontWeight.w600),
                ),
                trailing: Text(
                  entry['fits'] == true ? 'Fits' : 'No',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: entry['fits'] == true
                        ? LokalTheme.green
                        : LokalTheme.red,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final rule =
        pub != null ? (pub['revealedRule']?.toString() ?? '') : _rule.rule;
    final summary =
        pub != null ? (pub['summary']?.toString() ?? '') : _roundSummary;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Text(
                      'THE SECRET RULE WAS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: widget.game.accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      rule,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      summary,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.5, color: secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (isHost)
                GlassButton.custom(
                  onTap: _nextRound,
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: Text(
                    _round >= _maxRounds ? 'Final Scores' : 'Next Round',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
