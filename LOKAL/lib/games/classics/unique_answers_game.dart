import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/shared_prompts.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class UniqueAnswersGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const UniqueAnswersGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<UniqueAnswersGameScreen> createState() =>
      _UniqueAnswersGameScreenState();
}

class _UniqueAnswersGameScreenState extends State<UniqueAnswersGameScreen> {
  final _rng = Random();
  final TextEditingController _wordCtrl = TextEditingController();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 4;
  int _durationSecs = 45;
  int _secondsLeft = 45;
  Timer? _timer;
  String _category = '';
  String _letter = '';
  // Phases: setup -> write -> compare -> end
  String _phase = 'setup';
  final List<String> _myLocalList = [];
  Map<String, List<String>> _allLists = {};
  Set<String> _duplicateKeys = {}; // "playerId::wordIndex"

  static const _letters = 'ABCDEFGHLMNPRSTW';

  bool get isHost => widget.lanSession.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    widget.lanSession.addListener(_onLan);
    widget.lanSession.onGameReplayed = _onReplay;
    widget.lanSession.onRoomEnded = (_) {
      if (mounted) Navigator.of(context).pop();
    };
    if (isHost) {
      widget.lanSession.onHostReceivedAction = _onClientAction;
      _sync();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wordCtrl.dispose();
    widget.lanSession.removeListener(_onLan);
    if (widget.lanSession.onGameReplayed == _onReplay) {
      widget.lanSession.onGameReplayed = null;
    }
    super.dispose();
  }

  void _onLan() {
    if (mounted && !isHost) {
      setState(() => _players = widget.lanSession.players);
    }
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
      }
      _round = 1;
      _phase = 'setup';
      _sync();
    }
  }

  void _startRound() {
    _timer?.cancel();
    final categories = widget.prefs
        .resolveWords('unique_answers', SharedPrompts.uniqueAnswerCategories);
    _category = categories[_rng.nextInt(categories.length)];
    _letter = _letters[_rng.nextInt(_letters.length)];
    _myLocalList.clear();
    _allLists = {};
    _duplicateKeys = {};
    _secondsLeft = _durationSecs;
    _phase = 'write';
    _sync();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != 'write') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        _sync();
      } else {
        _secondsLeft = 0;
        _timer?.cancel();
        _finishWriting();
      }
    });
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'add_word' && _phase == 'write') {
      final word = payload['word']?.toString().trim() ?? '';
      if (word.isEmpty) return;
      final list = _allLists.putIfAbsent(pid, () => []);
      final norm = _normalize(word);
      if (!list.any((w) => _normalize(w) == norm)) {
        list.add(word);
      }
      _sync();
    }
  }

  static String _normalize(String input) {
    var s = input.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), '');
    if (s.length > 3 && s.endsWith('s')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  void _finishWriting() {
    // Auto-detect duplicates across players (ignoring case & simple plurals)
    final occurrences = <String, List<String>>{};
    for (final e in _allLists.entries) {
      for (var i = 0; i < e.value.length; i++) {
        final norm = _normalize(e.value[i]);
        occurrences.putIfAbsent(norm, () => []).add('${e.key}::$i');
      }
    }
    _duplicateKeys = {};
    for (final keys in occurrences.values) {
      if (keys.length > 1) {
        _duplicateKeys.addAll(keys);
      }
    }
    _phase = 'compare';
    _sync();
  }

  void _toggleDuplicate(String key) {
    if (!isHost) return;
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    if (_duplicateKeys.contains(key)) {
      _duplicateKeys.remove(key);
    } else {
      _duplicateKeys.add(key);
    }
    _sync();
  }

  void _scoreAndAdvance() {
    if (!isHost) return;
    for (final p in _players) {
      final list = _allLists[p.id] ?? const <String>[];
      for (var i = 0; i < list.length; i++) {
        if (!_duplicateKeys.contains('${p.id}::$i')) {
          p.score += 2;
        }
      }
    }
    if (_round >= _maxRounds) {
      _phase = 'end';
      _sync();
    } else {
      _round++;
      _startRound();
    }
  }

  void _addLocalWord() {
    final text = _wordCtrl.text.trim();
    if (text.isEmpty || _phase != 'write') return;
    _wordCtrl.clear();
    if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
    setState(() {
      if (!_myLocalList.any((w) => _normalize(w) == _normalize(text))) {
        _myLocalList.add(text);
      }
    });
    if (isHost) {
      _onClientAction(widget.prefs.deviceId, 'add_word', {'word': text});
    } else {
      widget.lanSession.sendAction('add_word', {'word': text});
    }
  }

  void _sync() {
    if (!isHost) return;
    widget.lanSession.pushState(
      {
        'round': _round,
        'phase': _phase,
        'secondsLeft': _secondsLeft,
        'category': _category,
        'letter': _letter,
        'allLists': _phase == 'compare' ? _allLists : <String, List<String>>{},
        'duplicates': _duplicateKeys.toList(),
      },
      updatedPlayers: _players,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final chip = LokalTheme.chip(context);

    final pub = !isHost ? widget.lanSession.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'setup') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final secs = pub != null
        ? ((pub['secondsLeft'] as num?)?.toInt() ?? _secondsLeft)
        : _secondsLeft;
    final cat = pub != null ? (pub['category']?.toString() ?? '') : _category;
    final letter = pub != null ? (pub['letter']?.toString() ?? '') : _letter;
    final allLists = pub != null
        ? ((pub['allLists'] as Map?)?.map((k, v) => MapEntry(
                k.toString(),
                (v as List?)?.map((e) => e.toString()).toList() ??
                    const <String>[])) ??
            <String, List<String>>{})
        : _allLists;
    final dupes = pub != null
        ? ((pub['duplicates'] as List?)?.map((e) => e.toString()).toSet() ??
            <String>{})
        : _duplicateKeys;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Unique Answers',
              subtitle: 'Round $round of $_maxRounds · Unique = +2 pts',
              accent: widget.game.accent,
              onClose: () async {
                await widget.lanSession.leaveOrClose();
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
                    title: 'Creative Genius!',
                    subtitle: 'Only original answers scored.',
                    accent: widget.game.accent,
                    players: _players,
                    canReplay: isHost,
                    onReplay: () => widget.lanSession.triggerReplay(),
                    onExit: () async {
                      await widget.lanSession.leaveOrClose();
                      if (mounted) Navigator.of(context).pop();
                    },
                    exitLabel: isHost ? 'Close Room' : 'Leave Room',
                  ),
                'compare' => _buildCompare(
                    primary, secondary, allLists, dupes, round),
                'write' => _buildWrite(
                    primary, secondary, card, chip, cat, letter, secs),
                _ => _buildSetup(primary, secondary),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetup(Color primary, Color secondary) {
    if (!isHost) {
      return Center(
        child: Text(
          'Waiting for Host to pick timer & start…',
          style: TextStyle(fontSize: 15, color: secondary),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ROUND TIMER',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: secondary)),
                  const SizedBox(height: 10),
                  GlassSegmentedControl(
                    segments: const [
                      GlassSegment(label: '30s'),
                      GlassSegment(label: '45s'),
                      GlassSegment(label: '60s'),
                    ],
                    selectedIndex:
                        _durationSecs == 30 ? 0 : (_durationSecs == 60 ? 2 : 1),
                    onSegmentSelected: (idx) => setState(
                        () => _durationSecs = [30, 45, 60][idx]),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GlassButton.custom(
                onTap: _startRound,
                width: double.infinity,
                height: 52,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.prominent,
                tintColor: widget.game.accent,
                child: const Text(
                  'Start Round 1',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWrite(
    Color primary,
    Color secondary,
    Color card,
    Color chip,
    String cat,
    String letter,
    int secs,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                '${secs}s',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: secs <= 8 ? LokalTheme.red : widget.game.accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$cat starting with "$letter"',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 21, fontWeight: FontWeight.w700, color: primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: CupertinoTextField(
                controller: _wordCtrl,
                placeholder: 'Type a "$letter..." answer…',
                style: TextStyle(color: primary, fontSize: 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(14),
                ),
                onSubmitted: (_) => _addLocalWord(),
              ),
            ),
            const SizedBox(width: 8),
            GlassButton.custom(
              onTap: _addLocalWord,
              width: 72,
              height: 44,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text('Add',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in _myLocalList)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(w,
                    style:
                        TextStyle(fontWeight: FontWeight.w600, color: primary)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompare(
    Color primary,
    Color secondary,
    Map<String, List<String>> allLists,
    Set<String> dupes,
    int round,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          isHost
              ? 'Tap any near-match to mark or unmark it as duplicate (0 pts):'
              : 'Unique answers score +2 pts! Host can mark near-matches.',
          style: TextStyle(
              fontSize: 13.5, fontWeight: FontWeight.w600, color: secondary),
        ),
        const SizedBox(height: 12),
        for (final p in _players) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6, top: 8),
            child: Row(
              children: [
                PlayerAvatar(player: p, size: 28),
                const SizedBox(width: 8),
                Text(p.name,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: primary)),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < (allLists[p.id]?.length ?? 0); i++)
                Builder(builder: (_) {
                  final key = '${p.id}::$i';
                  final isDupe = dupes.contains(key);
                  final word = allLists[p.id]![i];
                  return GestureDetector(
                    onTap: isHost ? () => _toggleDuplicate(key) : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: (isDupe ? LokalTheme.red : LokalTheme.green)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: isDupe ? LokalTheme.red : LokalTheme.green,
                        ),
                      ),
                      child: Text(
                        isDupe ? '$word (0)' : '$word (+2)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isDupe ? LokalTheme.red : LokalTheme.green,
                          decoration: isDupe
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ],
        const SizedBox(height: 22),
        if (isHost)
          GlassButton.custom(
            onTap: _scoreAndAdvance,
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              round >= _maxRounds ? 'Final Scores' : 'Award Points & Next Round',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white),
            ),
          ),
      ],
    );
  }
}
