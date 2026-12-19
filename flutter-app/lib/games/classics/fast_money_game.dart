import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class FastMoneyGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const FastMoneyGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<FastMoneyGameScreen> createState() => _FastMoneyGameScreenState();
}

class _FastMoneyGameScreenState extends State<FastMoneyGameScreen> {
  final _rng = Random();
  final List<TextEditingController> _ctrls =
      List.generate(5, (_) => TextEditingController());
  late List<Player> _players;
  int _playerIdx = 0;
  late List<FastMoneyQuestion> _questions;
  int _secondsLeft = 40;
  Timer? _timer;
  String _phase = 'ready'; // ready, play, results, end
  List<({String prompt, String answer, int pts})> _roundBreakdown = [];

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _pickQuestions();
    if (isLan) {
      widget.lanSession!.addListener(_onLan);
      widget.lanSession!.onGameReplayed = _onReplay;
      widget.lanSession!.onRoomEnded = (_) {
        if (mounted) Navigator.of(context).pop();
      };
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _onClientAction;
        _phase = 'play';
        _startClock();
        _syncLan();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) {
      c.dispose();
    }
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
      final indices = (widget.lanSession!.publicState['qIndices'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [];
      if (indices.length == 5) {
        _questions = indices.map((i) => ClassicsData.fastMoneyQuestions[i]).toList();
      }
      setState(() => _players = widget.lanSession!.players);
    }
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
      }
      _playerIdx = 0;
      _pickQuestions();
      _phase = isLan ? 'play' : 'ready';
      if (isLan) {
        _startClock();
        _syncLan();
      } else {
        setState(() {});
      }
    }
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit_fast') {
      final answers = (payload['answers'] as List?)?.map((e) => e.toString()).toList() ?? [];
      var total = 0;
      for (var i = 0; i < 5 && i < answers.length; i++) {
        total += _scoreAnswer(_questions[i], answers[i]);
      }
      _players.firstWhere((p) => p.id == pid).score += total;
      _syncLan();
    }
  }

  void _pickQuestions() {
    final copy = List<FastMoneyQuestion>.from(ClassicsData.fastMoneyQuestions)
      ..shuffle(_rng);
    _questions = copy.take(5).toList();
    for (final c in _ctrls) {
      c.clear();
    }
  }

  int _scoreAnswer(FastMoneyQuestion q, String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.isEmpty) return 0;
    for (final e in q.answers.entries) {
      if (lower.contains(e.key) || e.key.contains(lower)) {
        return e.value;
      }
    }
    return 4; // Participation survey match
  }

  void _startClock() {
    _timer?.cancel();
    _secondsLeft = 40;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _submit();
      }
    });
  }

  void _submit() {
    _timer?.cancel();
    final ans = _ctrls.map((c) => c.text.trim()).toList();
    _roundBreakdown = [];
    var total = 0;
    for (var i = 0; i < 5; i++) {
      final pts = _scoreAnswer(_questions[i], ans[i]);
      total += pts;
      _roundBreakdown.add((
        prompt: _questions[i].prompt,
        answer: ans[i].isEmpty ? '(Blank)' : ans[i],
        pts: pts,
      ));
    }

    if (isLan) {
      if (isHost) {
        _players.firstWhere((p) => p.id == widget.prefs.deviceId).score += total;
        _phase = 'results';
        _syncLan();
      } else {
        widget.lanSession!.sendAction('submit_fast', {'answers': ans});
        setState(() => _phase = 'results');
      }
    } else {
      _players[_playerIdx].score += total;
      setState(() => _phase = 'results');
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final indices = _questions
        .map((q) => ClassicsData.fastMoneyQuestions.indexOf(q))
        .toList();
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'qIndices': indices,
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
    final phase = pub != null && _phase != 'results'
        ? (pub['phase']?.toString() ?? 'play')
        : _phase;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Fast Money',
              subtitle: '5 Survey Questions in 40s',
              accent: widget.game.accent,
              onClose: () async {
                _timer?.cancel();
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
              child: switch (phase) {
                'ready' => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PlayerAvatar(player: _players[_playerIdx], size: 68),
                        const SizedBox(height: 14),
                        Text('${_players[_playerIdx].name}’s Sprint',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: primary)),
                        const SizedBox(height: 8),
                        Text('Answer 5 survey questions in 40 seconds with what MOST people would say!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, color: secondary)),
                        const SizedBox(height: 24),
                        GlassButton.custom(
                          onTap: () {
                            _pickQuestions();
                            _phase = 'play';
                            _startClock();
                            setState(() {});
                          },
                          width: double.infinity,
                          height: 54,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: widget.game.accent,
                          child: const Text('Start 40s Clock',
                              style: TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white)),
                        ),
                      ],
                    ),
                  ),
                'play' => ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Center(
                        child: Text(
                          '${_secondsLeft}s',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            color: _secondsLeft <= 10 ? LokalTheme.red : widget.game.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < 5; i++) ...[
                        Text('${i + 1}. ${_questions[i].prompt}',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary)),
                        const SizedBox(height: 6),
                        CupertinoTextField(
                          controller: _ctrls[i],
                          placeholder: 'Top crowd answer…',
                          style: TextStyle(color: primary),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(12)),
                        ),
                        const SizedBox(height: 12),
                      ],
                      GlassButton.custom(
                        onTap: _submit,
                        width: double.infinity,
                        height: 52,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.prominent,
                        tintColor: widget.game.accent,
                        child: const Text('Lock In Answers',
                            style: TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white)),
                      ),
                    ],
                  ),
                'results' => ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text('Survey Score Breakdown',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: primary)),
                      const SizedBox(height: 12),
                      GlassGroupedSection(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        margin: EdgeInsets.zero,
                        children: [
                          for (final b in _roundBreakdown)
                            GlassListTile(
                              title: Text(b.answer,
                                  style: TextStyle(fontWeight: FontWeight.w600, color: primary)),
                              subtitle: Text(b.prompt,
                                  style: TextStyle(fontSize: 12, color: secondary)),
                              trailing: Text('+${b.pts}',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: widget.game.accent)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (isHost)
                        GlassButton.custom(
                          onTap: () {
                            if (!isLan && _playerIdx + 1 < _players.length) {
                              setState(() {
                                _playerIdx++;
                                _phase = 'ready';
                              });
                            } else {
                              _phase = 'end';
                              if (isLan) _syncLan();
                              setState(() {});
                            }
                          },
                          width: double.infinity,
                          height: 52,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: widget.game.accent,
                          child: Text(
                            !isLan && _playerIdx + 1 < _players.length
                                ? 'Next Player'
                                : 'Final Leaderboard',
                            style: const TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white),
                          ),
                        ),
                    ],
                  ),
                _ => GameEndView(
                    title: 'Fast Money Winner!',
                    subtitle: 'Highest crowd-think score takes it.',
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
              },
            ),
          ],
        ),
      ),
    );
  }
}
