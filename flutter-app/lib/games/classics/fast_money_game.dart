import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

String normalizeFastMoneyAnswer(String answer) => answer
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool isDuplicateFastMoneyAnswer(String answer, Iterable<String> priorAnswers) {
  final normalized = normalizeFastMoneyAnswer(answer);
  return normalized.isNotEmpty &&
      priorAnswers.any(
        (prior) => normalizeFastMoneyAnswer(prior) == normalized,
      );
}

int scoreFastMoneyAnswer(FastMoneyQuestion question, String answer) {
  final normalized = normalizeFastMoneyAnswer(answer);
  if (normalized.isEmpty) return 0;
  for (final entry in question.answers.entries) {
    if (RegExp('\\b${RegExp.escape(entry.key)}\\b').hasMatch(normalized)) {
      return entry.value;
    }
  }
  return 0;
}

class FastMoneyGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const FastMoneyGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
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
  int _secondsLeft = 20;
  Timer? _timer;
  String _phase = 'ready'; // ready, play, results, end
  List<String> _firstAnswers = [];
  List<({String prompt, String answer, int pts})> _roundBreakdown = [];

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _pickQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _onReplay() {
    for (final p in _players) {
      p.score = 0;
    }
    _playerIdx = 0;
    _pickQuestions();
    _firstAnswers = [];
    _roundBreakdown = [];
    _phase = 'ready';
    setState(() {});
  }

  void _pickQuestions() {
    final copy = List<FastMoneyQuestion>.from(ClassicsData.fastMoneyQuestions)
      ..shuffle(_rng);
    _questions = copy.take(5).toList();
    for (final c in _ctrls) {
      c.clear();
    }
  }

  void _startClock() {
    _timer?.cancel();
    _secondsLeft = _playerIdx == 0 ? 20 : 25;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        setState(() => _secondsLeft = 0);
        _submit();
      }
    });
  }

  void _submit() {
    if (_phase != 'play') return;
    _timer?.cancel();
    final ans = _ctrls.map((c) => c.text.trim()).toList();
    _roundBreakdown = [];
    var total = 0;
    for (var i = 0; i < 5; i++) {
      final duplicate =
          _playerIdx == 1 && isDuplicateFastMoneyAnswer(ans[i], _firstAnswers);
      final pts = duplicate ? 0 : scoreFastMoneyAnswer(_questions[i], ans[i]);
      total += pts;
      _roundBreakdown.add((
        prompt: _questions[i].prompt,
        answer: duplicate
            ? '${ans[i]} (repeat — no points)'
            : (ans[i].isEmpty ? '(Blank)' : ans[i]),
        pts: pts,
      ));
    }

    if (_playerIdx == 0) _firstAnswers = ans;
    _players[_playerIdx].score += total;
    setState(() => _phase = 'results');
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final chip = LokalTheme.chip(context);
    final secondsPerTurn = _playerIdx == 0 ? 20 : 25;
    final teamScore =
        _players.fold<int>(0, (total, player) => total + player.score);

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Fast Money',
              subtitle:
                  'Contestant ${_playerIdx + 1} · $secondsPerTurn seconds',
              accent: widget.game.accent,
              onClose: () {
                _timer?.cancel();
                Navigator.of(context).pop();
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
              child: switch (_phase) {
                'ready' => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PlayerAvatar(player: _players[_playerIdx], size: 68),
                        const SizedBox(height: 14),
                        Text('${_players[_playerIdx].name}’s Fast Money Round',
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: primary)),
                        const SizedBox(height: 8),
                        Text(
                            _playerIdx == 0
                                ? 'Answer five survey questions in 20 seconds. Give the most popular answer you can.'
                                : 'Answer the same five questions in 25 seconds. Do not repeat the first player’s answers.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, color: secondary)),
                        const SizedBox(height: 24),
                        GlassButton.custom(
                          onTap: () {
                            _phase = 'play';
                            _startClock();
                            setState(() {});
                          },
                          width: double.infinity,
                          height: 54,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: widget.game.accent,
                          child: Text('Start $secondsPerTurn-Second Clock',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white)),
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
                            color: _secondsLeft <= 10
                                ? LokalTheme.red
                                : widget.game.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < 5; i++) ...[
                        Text('${i + 1}. ${_questions[i].prompt}',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: primary)),
                        const SizedBox(height: 6),
                        CupertinoTextField(
                          controller: _ctrls[i],
                          onChanged: (_) => setState(() {}),
                          placeholder: 'Your answer…',
                          style: TextStyle(color: primary),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                              color: chip,
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        if (_playerIdx == 1 &&
                            isDuplicateFastMoneyAnswer(
                              _ctrls[i].text,
                              _firstAnswers,
                            ))
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              'Repeat answer — enter a different response',
                              style: TextStyle(
                                fontSize: 12,
                                color: LokalTheme.red,
                              ),
                            ),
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
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: CupertinoColors.white)),
                      ),
                    ],
                  ),
                'results' => ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text('Survey Score Breakdown',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: primary)),
                      const SizedBox(height: 12),
                      GlassGroupedSection(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        margin: EdgeInsets.zero,
                        children: [
                          for (final b in _roundBreakdown)
                            GlassListTile(
                              title: Text(b.answer,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: primary)),
                              subtitle: Text(b.prompt,
                                  style: TextStyle(
                                      fontSize: 12, color: secondary)),
                              trailing: Text('+${b.pts}',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: widget.game.accent)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      GlassButton.custom(
                        onTap: () {
                          if (_playerIdx == 0) {
                            for (final controller in _ctrls) {
                              controller.clear();
                            }
                            setState(() {
                              _playerIdx = 1;
                              _phase = 'ready';
                            });
                          } else {
                            setState(() => _phase = 'end');
                          }
                        },
                        width: double.infinity,
                        height: 52,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.prominent,
                        tintColor: widget.game.accent,
                        child: Text(
                          _playerIdx == 0
                              ? 'Pass to Contestant 2'
                              : 'Final Results',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.white),
                        ),
                      ),
                    ],
                  ),
                _ => GameEndView(
                    title: teamScore >= 200
                        ? 'Fast Money Won!'
                        : 'Fast Money Round Over',
                    subtitle: 'Combined score: $teamScore / 200 points.',
                    accent: widget.game.accent,
                    players: _players,
                    canReplay: true,
                    onReplay: _onReplay,
                    onExit: () => Navigator.of(context).pop(),
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
