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

class WrongAnswersOnlyGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const WrongAnswersOnlyGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<WrongAnswersOnlyGameScreen> createState() =>
      _WrongAnswersOnlyGameScreenState();
}

class _WrongAnswersOnlyGameScreenState
    extends State<WrongAnswersOnlyGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _idx = 0;
  int _round = 1;
  final int _maxRounds = 10;
  int _secondsLeft = 6;
  Timer? _timer;
  late String _question;
  bool _waitingToStart = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _prepareNextQuestion();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _prepareNextQuestion() {
    _timer?.cancel();
    final pool = widget.prefs
        .resolveWords('wrong_answers_only', ClassicsData.wrongAnswersOnly);
    _question = pool[_rng.nextInt(pool.length)];
    _secondsLeft = 6;
    _waitingToStart = true;
    setState(() {});
  }

  void _startTurn() {
    _timer?.cancel();
    _waitingToStart = false;
    _secondsLeft = 6;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
        _advance(0);
      }
    });
    setState(() {});
  }

  void _advance(int delta) {
    _players[_idx].score += delta;
    if (_round >= _maxRounds) {
      _timer?.cancel();
      setState(() => _finished = true);
    } else {
      _round++;
      _idx = (_idx + 1) % _players.length;
      _prepareNextQuestion();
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
              title: 'Wrong Answers Only',
              subtitle: 'Question $_round of $_maxRounds',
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
                      title: 'Master of Nonsense!',
                      subtitle: 'Most creative wrong answers win.',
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
                        _prepareNextQuestion();
                      },
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 40)
                                .clamp(0.0, double.infinity),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PlayerAvatar(player: current, size: 54),
                                  const SizedBox(height: 8),
                                  Text('${current.name} — Answer WRONG!',
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: primary)),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  color: card,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: !_waitingToStart && _secondsLeft == 0
                                        ? LokalTheme.red
                                        : widget.game.accent
                                            .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: _waitingToStart
                                    ? Column(
                                        children: [
                                          Icon(CupertinoIcons.bolt_fill,
                                              size: 38,
                                              color: widget.game.accent),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Pass phone to ${current.name}',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w700,
                                              color: primary,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Tap Start when ${current.name} is ready — 6 seconds on the clock!',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                                fontSize: 13.5,
                                                color: secondary),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          Text(
                                            '${_secondsLeft}s',
                                            style: TextStyle(
                                              fontSize: 40,
                                              fontWeight: FontWeight.w700,
                                              color: _secondsLeft <= 2
                                                  ? LokalTheme.red
                                                  : widget.game.accent,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            _question,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 23,
                                              fontWeight: FontWeight.w700,
                                              color: primary,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Say the truth or freeze = Fail!',
                                            style: TextStyle(
                                                fontSize: 13, color: secondary),
                                          ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 20),
                              if (_waitingToStart)
                                GlassButton.custom(
                                  onTap: _startTurn,
                                  width: double.infinity,
                                  height: 54,
                                  shape: LokalTheme.btnShape,
                                  style: GlassButtonStyle.prominent,
                                  tintColor: widget.game.accent,
                                  child: Text(
                                      'Start ${current.name}’s Turn',
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: CupertinoColors.white)),
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: GlassButton.custom(
                                        enabled: _secondsLeft > 0,
                                        onTap: _secondsLeft > 0
                                            ? () => _advance(0)
                                            : () {},
                                        height: 52,
                                        shape: LokalTheme.btnShape,
                                        style: GlassButtonStyle.filled,
                                        tintColor: LokalTheme.red,
                                        child: const Text('Said Truth / Froze',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: LokalTheme.red)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: GlassButton.custom(
                                        enabled: _secondsLeft > 0,
                                        onTap: _secondsLeft > 0
                                            ? () => _advance(1)
                                            : () {},
                                        height: 52,
                                        shape: LokalTheme.btnShape,
                                        style: GlassButtonStyle.prominent,
                                        tintColor: LokalTheme.green,
                                        child: const Text('Hilarious! (+1)',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: CupertinoColors.white)),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
