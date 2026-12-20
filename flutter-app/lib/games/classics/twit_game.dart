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

class _TwitQuestion {
  final String question;
  final int answer;
  final String unit;
  const _TwitQuestion(this.question, this.answer, this.unit);
}

class TwitGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const TwitGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<TwitGameScreen> createState() => _TwitGameScreenState();
}

class _TwitGameScreenState extends State<TwitGameScreen> {
  final _rng = Random();
  final TextEditingController _numCtrl = TextEditingController();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 6;
  int _passIdx = 0;
  late _TwitQuestion _question;
  String _phase = 'guess'; // guess, reveal, end
  Map<String, int> _guesses = {};
  String _winnerName = '';

  static const _questions = [
    _TwitQuestion('How many hearts does an octopus have?', 3, 'hearts'),
    _TwitQuestion('What year was the very first iPhone released?', 2007, 'year'),
    _TwitQuestion('How many bones are in an adult human body?', 206, 'bones'),
    _TwitQuestion('How many minutes are in a full day?', 1440, 'minutes'),
    _TwitQuestion('How many keys are on a standard full-size piano?', 88, 'keys'),
    _TwitQuestion('In what year did humans first land on the Moon?', 1969, 'year'),
    _TwitQuestion('How many muscles are in a human tongue?', 8, 'muscles'),
    _TwitQuestion('How many time zones does France have (including territories)?', 12, 'time zones'),
    _TwitQuestion('How many teeth does an adult human normally have?', 32, 'teeth'),
    _TwitQuestion('How many kilometers is a full marathon (rounded)?', 42, 'km'),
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
        _newQuestion();
      }
    } else {
      _newQuestion();
    }
  }

  @override
  void dispose() {
    _numCtrl.dispose();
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
      _newQuestion();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'guess' && _phase == 'guess') {
      final val = int.tryParse(payload['value']?.toString() ?? '');
      if (val == null) return;
      _guesses[pid] = val;
      if (_guesses.length >= _players.length) {
        _scoreRound();
      } else {
        _syncLan();
      }
    }
  }

  void _newQuestion() {
    _question = _questions[_rng.nextInt(_questions.length)];
    _guesses = {};
    _passIdx = 0;
    _winnerName = '';
    _phase = 'guess';
    _numCtrl.clear();
    if (isLan) _syncLan();
    setState(() {});
  }

  void _submitLocal() {
    final val = int.tryParse(_numCtrl.text.trim());
    if (val == null) return;
    _guesses[_players[_passIdx].id] = val;
    _numCtrl.clear();
    if (_passIdx + 1 < _players.length) {
      setState(() => _passIdx++);
    } else {
      _scoreRound();
    }
  }

  void _scoreRound() {
    int bestDiff = 1 << 30;
    String? winId;
    for (final e in _guesses.entries) {
      final diff = (e.value - _question.answer).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        winId = e.key;
      }
    }
    if (winId != null) {
      final idx = _players.indexWhere((p) => p.id == winId);
      if (idx >= 0) {
        _players[idx].score += 2;
        _winnerName = _players[idx].name;
      }
    }
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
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
      _newQuestion();
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    widget.lanSession!.pushState(
      {
        'round': _round,
        'question': _question.question,
        'answer': _phase == 'reveal' ? _question.answer : null,
        'unit': _question.unit,
        'phase': _phase,
        'guesses': _phase == 'reveal' ? _guesses : <String, int>{},
        'submittedCount': _guesses.length,
        'winnerName': _winnerName,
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
    final phase = pub != null ? (pub['phase']?.toString() ?? 'guess') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final qText =
        pub != null ? (pub['question']?.toString() ?? '') : _question.question;
    final ansVal = pub != null
        ? ((pub['answer'] as num?)?.toInt() ?? 0)
        : _question.answer;
    final unit = pub != null ? (pub['unit']?.toString() ?? '') : _question.unit;
    final guesses = pub != null
        ? ((pub['guesses'] as Map?)?.cast<String, dynamic>() ?? {})
        : _guesses;
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _guesses.length;
    final winnerName =
        pub != null ? (pub['winnerName']?.toString() ?? '') : _winnerName;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Twit',
              subtitle: 'Question $round of $_maxRounds · Closest Wins',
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
                    title: 'Trivia Shark!',
                    subtitle: 'Closest numerical instincts win.',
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
                    primary, secondary, card, round, ansVal, unit, guesses, winnerName),
                _ => _buildGuess(
                    primary, secondary, card, chip, qText, subCount),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuess(
    Color primary,
    Color secondary,
    Color card,
    Color chip,
    String qText,
    int subCount,
  ) {
    final active = _players[_passIdx];
    final lanSubmitted = isLan && _guesses.containsKey(widget.prefs.deviceId);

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
                'CLOSEST NUMBER WINS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: widget.game.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                qText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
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
                '${active.name}’s Guess (${_passIdx + 1}/${_players.length})',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CupertinoTextField(
            controller: _numCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            placeholder: 'Enter a number…',
            style: TextStyle(color: primary, fontSize: 18),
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
                  : 'Reveal Answer!',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ] else if (!lanSubmitted) ...[
          CupertinoTextField(
            controller: _numCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            placeholder: 'Enter a number…',
            style: TextStyle(color: primary, fontSize: 18),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(height: 12),
          GlassButton.custom(
            onTap: () {
              final val = int.tryParse(_numCtrl.text.trim());
              if (val == null) return;
              _numCtrl.clear();
              if (isHost) {
                _onClientAction(
                    widget.prefs.deviceId, 'guess', {'value': val});
              } else {
                widget.lanSession!.sendAction('guess', {'value': val});
              }
              setState(() {});
            },
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text(
              'Lock In Guess',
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
                'Guess locked! Waiting for others ($subCount/${_players.length})',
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
    Color card,
    int round,
    int ansVal,
    String unit,
    Map<String, dynamic> guesses,
    String winnerName,
  ) {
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
              Text('EXACT ANSWER',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.game.accent)),
              const SizedBox(height: 6),
              Text(
                '$ansVal $unit',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$winnerName was closest (+2 pts)!',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: LokalTheme.green,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(p.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: primary)),
                trailing: Text(
                  guesses[p.id]?.toString() ?? '—',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.name == winnerName ? LokalTheme.green : primary,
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
