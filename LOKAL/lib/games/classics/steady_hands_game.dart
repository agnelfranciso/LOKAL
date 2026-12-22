import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class SteadyHandsGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const SteadyHandsGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<SteadyHandsGameScreen> createState() => _SteadyHandsGameScreenState();
}

class _SteadyHandsGameScreenState extends State<SteadyHandsGameScreen> {
  late List<Player> _players;
  int _idx = 0;
  int _sensitivity = 1; // 0: Easy, 1: Normal, 2: Hard
  // Phases: ready -> holding -> turn_result -> finished
  String _phase = 'ready';
  int _tenths = 0;
  double _shakeRatio = 0.0;
  bool _survivedFull = false;
  Timer? _clockTimer;
  StreamSubscription<UserAccelerometerEvent>? _accelSub;

  double get _threshold => switch (_sensitivity) {
        0 => 3.2, // Easy
        2 => 1.25, // Hard
        _ => 2.1, // Normal
      };

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
  }

  @override
  void dispose() {
    _stopSensors();
    super.dispose();
  }

  void _stopSensors() {
    _clockTimer?.cancel();
    _clockTimer = null;
    _accelSub?.cancel();
    _accelSub = null;
  }

  void _startHold() {
    _stopSensors();
    _tenths = 0;
    _shakeRatio = 0.0;
    _survivedFull = false;
    setState(() => _phase = 'holding');

    // Give 600ms grace period to settle hand before motion triggers
    var armed = false;
    Future.delayed(const Duration(milliseconds: 600), () {
      armed = true;
    });

    _clockTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _phase != 'holding') return;
      if (_tenths >= 600) {
        _survivedFull = true;
        _endHold();
        return;
      }
      setState(() => _tenths++);
    });

    _accelSub = userAccelerometerEventStream().listen((e) {
      if (!mounted || _phase != 'holding') return;
      final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      final ratio = (mag / _threshold).clamp(0.0, 1.5);
      if (armed && mag >= _threshold) {
        _endHold();
        return;
      }
      if ((ratio - _shakeRatio).abs() > 0.08) {
        setState(() => _shakeRatio = ratio.clamp(0.0, 1.0));
      }
    });
  }

  void _endHold() {
    _stopSensors();
    if (widget.prefs.hapticsEnabled) {
      _survivedFull
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.heavyImpact();
    }
    _players[_idx].score = _tenths;
    setState(() => _phase = 'turn_result');
  }

  void _nextPlayer() {
    if (_idx + 1 >= _players.length) {
      setState(() => _phase = 'finished');
    } else {
      setState(() {
        _idx++;
        _phase = 'ready';
      });
    }
  }

  String _formatTenths(int t) {
    final secs = (t / 10).toStringAsFixed(1);
    return '${secs}s';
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
              title: 'Steady Hands',
              subtitle: 'Player ${_idx + 1} of ${_players.length} · ${current.name}',
              accent: widget.game.accent,
              onClose: () {
                _stopSensors();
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
              child: _phase == 'finished'
                  ? GameEndView(
                      title: 'Steadiest Hands!',
                      subtitle: 'Scores shown in tenths of a second (600 = 60.0s).',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        setState(() {
                          _idx = 0;
                          _phase = 'ready';
                        });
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
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PlayerAvatar(player: current, size: 60),
                              const SizedBox(height: 10),
                              Text(
                                current.name,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (_phase == 'ready') ...[
                                Text(
                                  'SENSITIVITY',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: secondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GlassSegmentedControl(
                                  segments: const [
                                    GlassSegment(label: 'Easy'),
                                    GlassSegment(label: 'Normal'),
                                    GlassSegment(label: 'Hard'),
                                  ],
                                  selectedIndex: _sensitivity,
                                  onSegmentSelected: (v) =>
                                      setState(() => _sensitivity = v),
                                ),
                                const SizedBox(height: 18),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(22),
                                  decoration: BoxDecoration(
                                    color: card,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: border),
                                  ),
                                  child: Text(
                                    'Hold the phone flat in one hand for up to 60 seconds. Everyone else tries to make you laugh or flinch — no touching!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 14.5,
                                        height: 1.4,
                                        color: secondary),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                GlassButton.custom(
                                  onTap: _startHold,
                                  width: double.infinity,
                                  height: 54,
                                  shape: LokalTheme.btnShape,
                                  style: GlassButtonStyle.prominent,
                                  tintColor: widget.game.accent,
                                  child: const Text(
                                    'Hold Flat & Start!',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white,
                                    ),
                                  ),
                                ),
                              ] else if (_phase == 'holding') ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 38, horizontal: 24),
                                  decoration: BoxDecoration(
                                    color: card,
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: _shakeRatio > 0.65
                                          ? LokalTheme.red
                                          : widget.game.accent,
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _formatTenths(_tenths),
                                        style: TextStyle(
                                          fontSize: 50,
                                          fontWeight: FontWeight.w800,
                                          color: primary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'DON’T MOVE!',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.0,
                                          color: _shakeRatio > 0.65
                                              ? LokalTheme.red
                                              : widget.game.accent,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: Container(
                                          height: 8,
                                          width: double.infinity,
                                          color: LokalTheme.chip(context),
                                          alignment: Alignment.centerLeft,
                                          child: FractionallySizedBox(
                                            widthFactor: _shakeRatio,
                                            child: Container(
                                              color: _shakeRatio > 0.65
                                                  ? LokalTheme.red
                                                  : LokalTheme.green,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(26),
                                  decoration: BoxDecoration(
                                    color: card,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: border),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _survivedFull
                                            ? 'ROCK SOLID! 60.0s'
                                            : 'MOVED AT ${_formatTenths(_tenths)}!',
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          color: _survivedFull
                                              ? LokalTheme.green
                                              : LokalTheme.orange,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _survivedFull
                                            ? '${current.name} lasted the full 60 seconds!'
                                            : 'Motion sensor detected a shake.',
                                        style: TextStyle(
                                            fontSize: 14, color: secondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                GlassButton.custom(
                                  onTap: _nextPlayer,
                                  width: double.infinity,
                                  height: 52,
                                  shape: LokalTheme.btnShape,
                                  style: GlassButtonStyle.prominent,
                                  tintColor: widget.game.accent,
                                  child: Text(
                                    _idx + 1 < _players.length
                                        ? 'Next Player'
                                        : 'Final Standings',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white,
                                    ),
                                  ),
                                ),
                              ],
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
