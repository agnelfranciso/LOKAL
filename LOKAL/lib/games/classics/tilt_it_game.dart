import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class TiltItGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const TiltItGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<TiltItGameScreen> createState() => _TiltItGameScreenState();
}

class _TiltItGameScreenState extends State<TiltItGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  String _deck = 'Random Mix';
  int _playerIdx = 0;
  String _phase = 'deck'; // deck, ready, waiting_tilt, playing, summary
  int _secondsLeft = 60;
  Timer? _timer;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  DateTime _lastTilt = DateTime.fromMillisecondsSinceEpoch(0);
  Color? _flashColor;
  bool _orientationLocked = false;

  late List<String> _words;
  int _wordIdx = 0;
  final List<({String word, bool correct})> _results = [];

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _accelSub?.cancel();
    _restorePortrait();
    super.dispose();
  }

  void _lockLandscape() {
    if (_orientationLocked) return;
    _orientationLocked = true;
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _restorePortrait() {
    if (!_orientationLocked) return;
    _orientationLocked = false;
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  void _waitForForeheadTilt() {
    _lockLandscape();
    setState(() => _phase = 'waiting_tilt');
    _accelSub?.cancel();
    try {
      _accelSub = accelerometerEventStream().listen((e) {
        if (!mounted || _phase != 'waiting_tilt') return;
        // Phone held upright on forehead in landscape: |x| > 6.5 and |z| < 4.5
        if (e.x.abs() > 6.5 && e.z.abs() < 4.5) {
          _startTurn();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  void _startTurn() {
    _lockLandscape();
    _words = List<String>.from(
      ClassicsData.tiltDecks[_deck] ?? ClassicsData.tiltDecks['Random Mix']!,
    )..shuffle(_rng);
    _wordIdx = 0;
    _results.clear();
    _secondsLeft = 60;
    _phase = 'playing';
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();

    _accelSub?.cancel();
    try {
      _accelSub = accelerometerEventStream().listen((e) {
        if (!mounted || _phase != 'playing') return;
        final now = DateTime.now();
        if (now.difference(_lastTilt).inMilliseconds < 1100) return;
        if (e.z > 6.8) {
          _lastTilt = now;
          _recordAnswer(true);
        } else if (e.z < -6.8) {
          _lastTilt = now;
          _recordAnswer(false);
        }
      }, onError: (_) {});
    } catch (_) {}

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _endTurn();
      }
    });
    setState(() {});
  }

  void _recordAnswer(bool correct) {
    if (_phase != 'playing') return;
    if (widget.prefs.hapticsEnabled) {
      correct ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    }
    _results.add((word: _words[_wordIdx % _words.length], correct: correct));
    if (correct) _players[_playerIdx].score += 1;
    _wordIdx++;
    _flashColor = correct ? LokalTheme.green : LokalTheme.orange;
    setState(() {});
    Future.delayed(const Duration(milliseconds: 260), () {
      if (mounted) setState(() => _flashColor = null);
    });
  }

  void _endTurn() {
    _timer?.cancel();
    _accelSub?.cancel();
    _restorePortrait();
    setState(() => _phase = 'summary');
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    return CupertinoPageScaffold(
      backgroundColor: _flashColor?.withValues(alpha: 0.25) ?? LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Tilt It',
              subtitle: '$_deck · ${_players[_playerIdx].name}',
              accent: widget.game.accent,
              onClose: () {
                _restorePortrait();
                Navigator.of(context).pop();
              },
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: switch (_phase) {
                'deck' => _buildDeckPicker(primary, secondary, card, border),
                'ready' => _buildReady(primary, secondary, card),
                'waiting_tilt' => _buildWaitingTilt(primary, secondary, card),
                'playing' => _buildPlaying(primary, secondary, card, border),
                _ => _buildSummary(primary, secondary, card, border),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckPicker(Color primary, Color secondary, Color card, Color border) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('SELECT A DECK',
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: secondary)),
        const SizedBox(height: 10),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final d in ClassicsData.tiltDecks.keys)
              GlassListTile(
                onTap: () => setState(() {
                  _deck = d;
                  _phase = 'ready';
                }),
                title: Text(d, style: TextStyle(fontWeight: FontWeight.w600, color: primary)),
                trailing: Icon(CupertinoIcons.chevron_right, size: 15, color: secondary),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildReady(Color primary, Color secondary, Color card) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PlayerAvatar(player: _players[_playerIdx], size: 70),
          const SizedBox(height: 16),
          Text(
            '${_players[_playerIdx].name}’s Turn',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: primary),
          ),
          const SizedBox(height: 8),
          Text(
            'Hold phone to your forehead facing the group.\nTilt DOWN = Correct · Tilt UP = Skip',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.4, color: secondary),
          ),
          const SizedBox(height: 28),
          GlassButton.custom(
            onTap: _waitForForeheadTilt,
            width: double.infinity,
            height: 54,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text('Hold to Forehead to Start',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: CupertinoColors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingTilt(Color primary, Color secondary, Color card) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(CupertinoIcons.device_phone_landscape,
              size: 56, color: widget.game.accent),
          const SizedBox(height: 14),
          Text(
            'Place Phone on Forehead',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: primary),
          ),
          const SizedBox(height: 6),
          Text(
            'Hold upright facing the group — the 60s timer starts automatically!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: secondary),
          ),
          const SizedBox(height: 20),
          CupertinoButton(
            onPressed: _startTurn,
            child: Text('Start Manually',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: widget.game.accent)),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaying(Color primary, Color secondary, Color card, Color border) {
    final word = _words[_wordIdx % _words.length];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            '${_secondsLeft}s',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: _secondsLeft <= 10 ? LokalTheme.red : widget.game.accent,
            ),
          ),
          const Spacer(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 54, horizontal: 24),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: widget.game.accent.withValues(alpha: 0.5), width: 1.5),
            ),
            child: Text(
              word,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: primary,
              ),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: GlassButton.custom(
                  onTap: () => _recordAnswer(false),
                  height: 54,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.filled,
                  tintColor: LokalTheme.orange,
                  child: const Text('Skip (Tilt Up)',
                      style: TextStyle(fontWeight: FontWeight.w600, color: LokalTheme.orange)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassButton.custom(
                  onTap: () => _recordAnswer(true),
                  height: 54,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: LokalTheme.green,
                  child: const Text('Got It (Tilt Down)',
                      style: TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(Color primary, Color secondary, Color card, Color border) {
    final correctCount = _results.where((r) => r.correct).length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          '${_players[_playerIdx].name} scored $correctCount!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: primary),
        ),
        const SizedBox(height: 16),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final r in _results)
              GlassListTile(
                title: Text(r.word, style: TextStyle(color: primary)),
                trailing: Icon(
                  r.correct ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.forward_fill,
                  color: r.correct ? LokalTheme.green : LokalTheme.orange,
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        GlassButton.custom(
          onTap: () {
            setState(() {
              _playerIdx = (_playerIdx + 1) % _players.length;
              _phase = 'ready';
            });
          },
          width: double.infinity,
          height: 52,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: widget.game.accent,
          child: Text(
            'Next: ${_players[(_playerIdx + 1) % _players.length].name}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: CupertinoColors.white),
          ),
        ),
      ],
    );
  }
}
