import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class ActivityGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const ActivityGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<ActivityGameScreen> createState() => _ActivityGameScreenState();
}

class _ActivityGameScreenState extends State<ActivityGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _idx = 0;
  int _round = 1;
  bool _acting = false;
  int _secondsLeft = 60;
  Timer? _timer;
  late String _word;
  late String _mode; // Describe, Act It Out, One-Word Clue
  int _pointsValue = 3;
  bool _finished = false;

  static const _modes = ['Describe (No Saying Word)', 'Act It Out', 'One-Word Clue'];
  late final List<String> _pool = [
    ...ClassicsData.tiltDecks['Act It Out']!,
    ...ClassicsData.tiltDecks['Animals']!,
    ...ClassicsData.tiltDecks['Movies & TV']!,
  ];

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _pickChallenge();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pickChallenge() {
    _word = _pool[_rng.nextInt(_pool.length)];
    _mode = _modes[_round % _modes.length];
    _pointsValue = [3, 4, 5][_rng.nextInt(3)];
  }

  void _startRound() {
    _timer?.cancel();
    _acting = true;
    _secondsLeft = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
        _finishTurn(0);
      }
    });
    setState(() {});
  }

  void _finishTurn(int delta) {
    _timer?.cancel();
    _acting = false;
    _players[_idx].score += delta;
    if (_round >= _players.length * 2) {
      setState(() => _finished = true);
    } else {
      _round++;
      _idx = (_idx + 1) % _players.length;
      _pickChallenge();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final current = _players[_idx];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Activity',
              subtitle: 'Turn $_round · ${current.name} ($_pointsValue pts)',
              accent: widget.game.accent,
              onClose: () => Navigator.of(context).pop(),
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle,
                      size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: _finished
                  ? GameEndView(
                      title: 'Activity Champions!',
                      subtitle: 'Describe, act, and one-word clues.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        _round = 1;
                        _idx = 0;
                        _finished = false;
                        _acting = false;
                        _pickChallenge();
                        setState(() {});
                      },
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : (!_acting
                      ? PassDeviceCurtain(
                          player: current,
                          instruction:
                              'Swipe up & hold to peek at your Activity card',
                          accent: widget.game.accent,
                          nextButtonLabel: 'Start 60s Timer',
                          revealedContent: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _mode.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: widget.game.accent,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _word,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Worth $_pointsValue points!',
                                style:
                                    TextStyle(fontSize: 13, color: secondary),
                              ),
                            ],
                          ),
                          onDone: _startRound,
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            physics: const BouncingScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (constraints.maxHeight - 40)
                                    .clamp(0.0, double.infinity),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _mode,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: widget.game.accent,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 38, horizontal: 24),
                                    decoration: BoxDecoration(
                                      color: card,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: widget.game.accent
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          '${_secondsLeft}s',
                                          style: TextStyle(
                                            fontSize: 44,
                                            fontWeight: FontWeight.w800,
                                            color: _secondsLeft <= 10
                                                ? LokalTheme.red
                                                : primary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Worth $_pointsValue pts if guessed!',
                                          style: TextStyle(
                                              fontSize: 14, color: secondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: GlassButton.custom(
                                          onTap: () => _finishTurn(0),
                                          height: 52,
                                          shape: LokalTheme.btnShape,
                                          style: GlassButtonStyle.filled,
                                          tintColor: LokalTheme.red,
                                          child: const Text(
                                            'Time Up (0)',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: LokalTheme.red),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: GlassButton.custom(
                                          onTap: () {
                                            if (widget.prefs.hapticsEnabled) {
                                              HapticFeedback.mediumImpact();
                                            }
                                            _finishTurn(_pointsValue);
                                          },
                                          height: 52,
                                          shape: LokalTheme.btnShape,
                                          style: GlassButtonStyle.prominent,
                                          tintColor: LokalTheme.green,
                                          child: Text(
                                            'Guessed! (+$_pointsValue)',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: CupertinoColors.white),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )),
            ),
          ],
        ),
      ),
    );
  }
}
