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

class MajorityRulesGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const MajorityRulesGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<MajorityRulesGameScreen> createState() =>
      _MajorityRulesGameScreenState();
}

class _MajorityRulesGameScreenState extends State<MajorityRulesGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 10;
  late List<MajorityQuestionData> _deck;
  late MajorityQuestionData _current;
  String _phase = 'pick'; // pick, reveal, end
  int _secondsLeft = 10;
  Timer? _timer;
  Map<String, int> _picks = {};
  Set<int> _winningIndices = {};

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
      _startNewMatch();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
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
    if (isHost) _startNewMatch();
  }

  void _startNewMatch() {
    for (final p in _players) {
      p.score = 0;
    }
    _deck = List<MajorityQuestionData>.from(SharedPrompts.majorityRulesQuestions)
      ..shuffle(_rng);
    _round = 1;
    _startRound();
  }

  void _startRound() {
    _timer?.cancel();
    _current = _deck[(_round - 1) % _deck.length];
    _picks = {};
    _winningIndices = {};
    _secondsLeft = 10;
    _phase = 'pick';
    _sync();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != 'pick') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        _sync();
      } else {
        _secondsLeft = 0;
        _timer?.cancel();
        _resolveRound();
      }
    });
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'pick' && _phase == 'pick') {
      final idx = (payload['index'] as num?)?.toInt();
      if (idx == null || idx < 0 || idx > 3) return;
      _picks[pid] = idx;
      if (_picks.length >= _players.length) {
        _timer?.cancel();
        _resolveRound();
      } else {
        _sync();
      }
    }
  }

  void _resolveRound() {
    final counts = [0, 0, 0, 0];
    for (final idx in _picks.values) {
      if (idx >= 0 && idx < 4) counts[idx]++;
    }
    final maxCount = counts.reduce(max);
    _winningIndices = {};
    if (maxCount > 0) {
      for (var i = 0; i < 4; i++) {
        if (counts[i] == maxCount) _winningIndices.add(i);
      }
      for (final e in _picks.entries) {
        if (_winningIndices.contains(e.value)) {
          final pIdx = _players.indexWhere((p) => p.id == e.key);
          if (pIdx >= 0) _players[pIdx].score += 1;
        }
      }
    }
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    _phase = 'reveal';
    _sync();
  }

  void _nextRound() {
    if (_round >= _maxRounds) {
      _phase = 'end';
      _sync();
    } else {
      _round++;
      _startRound();
    }
  }

  void _sync() {
    if (!isHost) return;
    widget.lanSession.pushState(
      {
        'round': _round,
        'phase': _phase,
        'secondsLeft': _secondsLeft,
        'question': _current.question,
        'options': _current.options,
        'picks': _phase == 'reveal' ? _picks : <String, int>{},
        'pickedCount': _picks.length,
        'winners': _winningIndices.toList(),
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
    final border = LokalTheme.border(context);

    final pub = !isHost ? widget.lanSession.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'pick') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final secs = pub != null
        ? ((pub['secondsLeft'] as num?)?.toInt() ?? _secondsLeft)
        : _secondsLeft;
    final question =
        pub != null ? (pub['question']?.toString() ?? '') : _current.question;
    final options = pub != null
        ? ((pub['options'] as List?)?.map((e) => e.toString()).toList() ??
            const <String>[])
        : _current.options;
    final picks = pub != null
        ? ((pub['picks'] as Map?)?.cast<String, dynamic>() ?? {})
        : _picks;
    final pickedCount = pub != null
        ? ((pub['pickedCount'] as num?)?.toInt() ?? 0)
        : _picks.length;
    final winners = pub != null
        ? ((pub['winners'] as List?)
                ?.map((e) => (e as num).toInt())
                .toSet() ??
            <int>{})
        : _winningIndices;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Majority Rules',
              subtitle: 'Round $round of $_maxRounds · Match the Crowd',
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
                    title: 'Crowd Whisperer!',
                    subtitle: 'Best at predicting the group wins.',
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
                'reveal' => _buildReveal(primary, secondary, card, border,
                    question, options, picks, winners, round),
                _ => _buildPick(primary, secondary, card, border, question,
                    options, secs, pickedCount),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPick(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    String question,
    List<String> options,
    int secs,
    int pickedCount,
  ) {
    final myPick = _picks[widget.prefs.deviceId];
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
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: secs <= 3 ? LokalTheme.red : widget.game.accent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                question,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, color: primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassButton.custom(
              onTap: myPick != null
                  ? () {}
                  : () {
                      if (widget.prefs.hapticsEnabled) {
                        HapticFeedback.selectionClick();
                      }
                      if (isHost) {
                        _picks[widget.prefs.deviceId] = i;
                        _onClientAction(
                            widget.prefs.deviceId, 'pick', {'index': i});
                      } else {
                        setState(() => _picks[widget.prefs.deviceId] = i);
                        widget.lanSession.sendAction('pick', {'index': i});
                      }
                    },
              width: double.infinity,
              height: 54,
              shape: LokalTheme.btnShape,
              style: myPick == i
                  ? GlassButtonStyle.prominent
                  : GlassButtonStyle.filled,
              tintColor: myPick == i ? widget.game.accent : border,
              child: Text(
                options[i],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: myPick == i ? CupertinoColors.white : primary,
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Locked in: $pickedCount / ${_players.length}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: secondary),
        ),
      ],
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    String question,
    List<String> options,
    Map<String, dynamic> picks,
    Set<int> winners,
    int round,
  ) {
    final counts = [0, 0, 0, 0];
    for (final v in picks.values) {
      final idx = (v as num?)?.toInt() ?? -1;
      if (idx >= 0 && idx < 4) counts[idx]++;
    }
    final total = picks.length.clamp(1, 999);

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          question,
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700, color: primary),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < options.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: winners.contains(i) ? LokalTheme.green : border,
                width: winners.contains(i) ? 1.5 : 0.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        options[i],
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: winners.contains(i)
                              ? LokalTheme.green
                              : primary,
                        ),
                      ),
                    ),
                    Text(
                      '${counts[i]} (${((counts[i] / total) * 100).round()}%)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: winners.contains(i)
                            ? LokalTheme.green
                            : secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 10,
                    width: double.infinity,
                    color: LokalTheme.chip(context),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: (counts[i] / total).clamp(0.0, 1.0),
                      child: Container(
                        color: winners.contains(i)
                            ? LokalTheme.green
                            : widget.game.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        if (isHost)
          GlassButton.custom(
            onTap: _nextRound,
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              round >= _maxRounds ? 'Final Scores' : 'Next Question',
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
