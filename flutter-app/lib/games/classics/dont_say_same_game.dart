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

class DontSaySameGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const DontSaySameGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<DontSaySameGameScreen> createState() => _DontSaySameGameScreenState();
}

class _DontSaySameGameScreenState extends State<DontSaySameGameScreen> {
  final _rng = Random();
  final TextEditingController _ctrl = TextEditingController();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 6;
  int _passIdx = 0;
  String _prompt = '';
  String _phase = 'answer'; // answer, reveal, end
  Map<String, String> _answers = {};
  Set<String> _matchedIds = {};

  static const _prompts = [
    'Name a pizza topping',
    'Name a planet in our solar system',
    'Name a primary or rainbow color',
    'Name a classic breakfast food',
    'Name an ocean animal',
    'Name a superhero',
    'Name a fast food chain',
    'Name a musical instrument',
    'Name a month of the year',
    'Name a sport played with a ball',
    'Name a fruit that grows on a tree',
    'Name a capital city',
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
        _newPrompt();
      }
    } else {
      _newPrompt();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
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
      _newPrompt();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit' && _phase == 'answer') {
      final ans = payload['text']?.toString().trim() ?? '';
      if (ans.isEmpty) return;
      _answers[pid] = ans;
      if (_answers.length >= _players.length) {
        _scoreMatches();
      } else {
        _syncLan();
      }
    }
  }

  void _newPrompt() {
    _prompt = _prompts[_rng.nextInt(_prompts.length)];
    _answers = {};
    _matchedIds = {};
    _passIdx = 0;
    _phase = 'answer';
    _ctrl.clear();
    if (isLan) _syncLan();
    setState(() {});
  }

  void _submitLocal() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _answers[_players[_passIdx].id] = text;
    _ctrl.clear();
    if (_passIdx + 1 < _players.length) {
      setState(() => _passIdx++);
    } else {
      _scoreMatches();
    }
  }

  void _scoreMatches() {
    final byNormalized = <String, List<String>>{};
    for (final e in _answers.entries) {
      final norm = e.value.trim().toLowerCase();
      byNormalized.putIfAbsent(norm, () => []).add(e.key);
    }
    _matchedIds = {};
    for (final ids in byNormalized.values) {
      if (ids.length > 1) {
        _matchedIds.addAll(ids);
      }
    }
    for (final p in _players) {
      if (!_matchedIds.contains(p.id) && _answers.containsKey(p.id)) {
        p.score += 1;
      }
    }
    if (widget.prefs.hapticsEnabled) {
      if (_matchedIds.isNotEmpty) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    }
    _phase = 'reveal';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _nextRound() {
    if (_round >= _maxRounds) {
      _phase = 'end';
      if (isLan) _syncLan();
      setState(() {});
    } else {
      _round++;
      _newPrompt();
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    widget.lanSession!.pushState(
      {
        'round': _round,
        'prompt': _prompt,
        'phase': _phase,
        'answers': _phase == 'reveal' ? _answers : <String, String>{},
        'submittedCount': _answers.length,
        'matchedIds': _matchedIds.toList(),
      },
      updatedPlayers: _players,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final chip = LokalTheme.chip(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'answer') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final prompt = pub != null ? (pub['prompt']?.toString() ?? '') : _prompt;
    final answers = pub != null
        ? ((pub['answers'] as Map?)?.cast<String, dynamic>() ?? {})
        : _answers;
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _answers.length;
    final matched = pub != null
        ? ((pub['matchedIds'] as List?)?.map((e) => e.toString()).toSet() ?? {})
        : _matchedIds;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Don’t Say The Same',
              subtitle: 'Round $round of $_maxRounds · Unique = +1 pt',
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
                    title: 'Original Thinkers Win!',
                    subtitle: 'Unique answers beat the hive mind.',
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
                'reveal' => _buildReveal(
                    primary, secondary, round, answers, matched),
                _ => _buildAnswer(
                    primary, secondary, card, chip, prompt, subCount),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswer(
    Color primary,
    Color secondary,
    Color card,
    Color chip,
    String prompt,
    int subCount,
  ) {
    final active = _players[_passIdx];
    final lanSubmitted = isLan && _answers.containsKey(widget.prefs.deviceId);

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                'AVOID MATCHING ANYONE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: widget.game.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                prompt,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (!isLan) ...[
          Row(
            children: [
              PlayerAvatar(player: active, size: 36),
              const SizedBox(width: 10),
              Text(
                '${active.name}’s Secret Answer (${_passIdx + 1}/${_players.length})',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CupertinoTextField(
            controller: _ctrl,
            placeholder: 'Type a unique answer…',
            style: TextStyle(color: primary, fontSize: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(14),
            ),
            onSubmitted: (_) => _submitLocal(),
          ),
          const SizedBox(height: 12),
          GlassButton.custom(
            onTap: _submitLocal,
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              _passIdx + 1 < _players.length
                  ? 'Lock In & Pass'
                  : 'Reveal All Answers!',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ] else if (!lanSubmitted) ...[
          CupertinoTextField(
            controller: _ctrl,
            placeholder: 'Type a unique answer…',
            style: TextStyle(color: primary, fontSize: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(height: 12),
          GlassButton.custom(
            onTap: () {
              final text = _ctrl.text.trim();
              if (text.isEmpty) return;
              _ctrl.clear();
              if (isHost) {
                _onClientAction(
                    widget.prefs.deviceId, 'submit', {'text': text});
              } else {
                widget.lanSession!.sendAction('submit', {'text': text});
              }
              setState(() {});
            },
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text(
              'Lock In Answer',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ] else
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Locked in! Waiting for others ($subCount/${_players.length})',
                style: TextStyle(fontSize: 14.5, color: secondary),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    int round,
    Map<String, dynamic> answers,
    Set<String> matched,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          matched.isEmpty
              ? 'Zero matches! Everyone gets +1 pt!'
              : 'Matched players score 0; unique answers get +1 pt!',
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: primary),
        ),
        const SizedBox(height: 12),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(
                  answers[p.id]?.toString() ?? '—',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: matched.contains(p.id) ? LokalTheme.red : primary,
                  ),
                ),
                subtitle: Text(p.name,
                    style: TextStyle(fontSize: 12.5, color: secondary)),
                trailing: Text(
                  matched.contains(p.id) ? 'MATCHED (0)' : 'UNIQUE (+1)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: matched.contains(p.id)
                        ? LokalTheme.red
                        : LokalTheme.green,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (isHost)
          GlassButton.custom(
            onTap: _nextRound,
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              round >= _maxRounds ? 'Final Scores' : 'Next Round',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
      ],
    );
  }
}
