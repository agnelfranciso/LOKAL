import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class _TabuuCard {
  final String word;
  final List<String> forbidden;
  const _TabuuCard(this.word, this.forbidden);
}

class TabuuGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const TabuuGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<TabuuGameScreen> createState() => _TabuuGameScreenState();
}

class _TabuuGameScreenState extends State<TabuuGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _idx = 0;
  int _round = 1;
  bool _running = false;
  int _secondsLeft = 60;
  Timer? _timer;
  late _TabuuCard _card;
  bool _finished = false;

  static const _deck = [
    _TabuuCard('Pizza', ['Cheese', 'Slice', 'Pepperoni', 'Oven']),
    _TabuuCard('Smartphone', ['Phone', 'Call', 'Screen', 'App']),
    _TabuuCard('Beach', ['Sand', 'Ocean', 'Sun', 'Swim']),
    _TabuuCard('Coffee', ['Drink', 'Caffeine', 'Morning', 'Mug']),
    _TabuuCard('Airplane', ['Fly', 'Wings', 'Sky', 'Airport']),
    _TabuuCard('Guitar', ['Strings', 'Music', 'Play', 'Rock']),
    _TabuuCard('Snowman', ['Winter', 'Cold', 'Carrot', 'Ice']),
    _TabuuCard('Birthday', ['Cake', 'Candles', 'Party', 'Year']),
    _TabuuCard('Dentist', ['Teeth', 'Brush', 'Doctor', 'Cavity']),
    _TabuuCard('Netflix', ['Movie', 'Watch', 'Stream', 'Show']),
    _TabuuCard('Bicycle', ['Wheels', 'Pedal', 'Ride', 'Handlebar']),
    _TabuuCard('Chocolate', ['Sweet', 'Cocoa', 'Candy', 'Brown']),
    _TabuuCard('Football', ['Goal', 'Ball', 'Kick', 'Field']),
    _TabuuCard('Astronaut', ['Space', 'Moon', 'Rocket', 'Helmet']),
  ];

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _draw();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _draw() {
    _card = _deck[_rng.nextInt(_deck.length)];
  }

  void _startTurn() {
    _timer?.cancel();
    _running = true;
    _secondsLeft = 60;
    _draw();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
        _endTurn();
      }
    });
    setState(() {});
  }

  void _endTurn() {
    _timer?.cancel();
    _running = false;
    if (_round >= _players.length) {
      setState(() => _finished = true);
    } else {
      _round++;
      _idx = (_idx + 1) % _players.length;
      _draw();
      setState(() {});
    }
  }

  void _score(int delta) {
    if (!_running) return;
    if (widget.prefs.hapticsEnabled) {
      delta > 0
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.heavyImpact();
    }
    _players[_idx].score += delta;
    _draw();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final current = _players[_idx];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Tabuu',
              subtitle: 'Turn $_round of ${_players.length} · ${current.name}',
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
                      title: 'Tabuu Wordsmiths!',
                      subtitle: 'Fastest clue-givers without slip-ups win.',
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
                        _running = false;
                        _draw();
                        setState(() {});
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
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  PlayerAvatar(player: current, size: 42),
                                  const SizedBox(width: 10),
                                  Text(
                                    _running
                                        ? '${_secondsLeft}s remaining'
                                        : '${current.name} is Describing',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: _running && _secondsLeft <= 10
                                          ? LokalTheme.red
                                          : primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: card,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: border),
                                ),
                                child: !_running
                                    ? Column(
                                        children: [
                                          Icon(CupertinoIcons.speaker_slash_fill,
                                              size: 38,
                                              color: widget.game.accent),
                                          const SizedBox(height: 10),
                                          Text(
                                            'Describe the target word WITHOUT saying the 4 forbidden words!',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: primary,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Let one opponent watch the screen to hit Buzzer!',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                                fontSize: 13, color: secondary),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          Text(
                                            _card.word.toUpperCase(),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w800,
                                              color: widget.game.accent,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            'FORBIDDEN WORDS',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.8,
                                              color: LokalTheme.red,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          for (final f in _card.forbidden)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 3),
                                              child: Text(
                                                f,
                                                style: TextStyle(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: primary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 16),
                              if (!_running)
                                GlassButton.custom(
                                  onTap: _startTurn,
                                  width: double.infinity,
                                  height: 54,
                                  shape: LokalTheme.btnShape,
                                  style: GlassButtonStyle.prominent,
                                  tintColor: widget.game.accent,
                                  child: const Text(
                                    'Start 60s Round',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white,
                                    ),
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: GlassButton.custom(
                                        onTap: () => _score(-1),
                                        height: 52,
                                        shape: LokalTheme.btnShape,
                                        style: GlassButtonStyle.filled,
                                        tintColor: LokalTheme.red,
                                        child: const Text(
                                          'Buzzer (-1)',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: LokalTheme.red,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: GlassButton.custom(
                                        onTap: () => _score(1),
                                        height: 52,
                                        shape: LokalTheme.btnShape,
                                        style: GlassButtonStyle.prominent,
                                        tintColor: LokalTheme.green,
                                        child: const Text(
                                          'Guessed! (+1)',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: CupertinoColors.white,
                                          ),
                                        ),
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
