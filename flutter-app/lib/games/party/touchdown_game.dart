import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_party.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class TouchdownGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const TouchdownGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<TouchdownGameScreen> createState() => _TouchdownGameScreenState();
}

class _TouchdownGameScreenState extends State<TouchdownGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _activeIdx = 0;
  int _roundDuration = 25;
  int _secondsLeft = 25;
  int _yards = 0;
  String _category = '';
  bool _running = false;
  bool _finished = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _pickCategory();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pickCategory() {
    _category = PartyData
        .touchdownCategories[_rng.nextInt(PartyData.touchdownCategories.length)];
  }

  void _startDrive() {
    _timer?.cancel();
    _yards = 0;
    _secondsLeft = _roundDuration;
    _running = true;
    _pickCategory();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        _running = false;
        if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
        _nextPlayer();
      }
    });
    setState(() {});
  }

  void _advance10Yards() {
    if (!_running) return;
    if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
    _yards += 10;
    if (_yards >= 100) {
      _timer?.cancel();
      _running = false;
      _players[_activeIdx].score += 7;
      if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
      if (_players[_activeIdx].score >= 21) {
        _finished = true;
      } else {
        _nextPlayer();
      }
    }
    setState(() {});
  }

  void _nextPlayer() {
    _activeIdx = (_activeIdx + 1) % _players.length;
    setState(() {});
  }

  void _openGearSettings() {
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            final primary = LokalTheme.primaryText(sheetCtx);
            return InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Touchdown Settings',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: primary)),
                    const SizedBox(height: 16),
                    Text('Drive Timer: ${_roundDuration}s',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: primary)),
                    const SizedBox(height: 8),
                    GlassSlider(
                      value: _roundDuration.toDouble(),
                      min: 15,
                      max: 45,
                      divisions: 6,
                      onChanged: (v) {
                        setSheet(() => _roundDuration = v.round());
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 16),
                    GlassButton.custom(
                      onTap: () {
                        _pickCategory();
                        setState(() {});
                        Navigator.of(sheetCtx).pop();
                      },
                      width: double.infinity,
                      height: 48,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: widget.game.accent,
                      child: const Text('Switch Category Now',
                          style: TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final current = _players[_activeIdx];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Touchdown',
              subtitle: 'First to 21 pts (3 Touchdowns)',
              accent: widget.game.accent,
              onClose: () => Navigator.of(context).pop(),
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.gear, size: 18, color: primary),
                  onPressed: _openGearSettings,
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: _finished
                  ? GameEndView(
                      title: 'TOUCHDOWN CHAMPION!',
                      subtitle: '${current.name} crossed 21 points!',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        _activeIdx = 0;
                        _finished = false;
                        _yards = 0;
                        _running = false;
                        setState(() {});
                      },
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${current.name}’s Drive',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: primary)),
                              Text('${current.score} pts',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: widget.game.accent)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Field progress bar
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: border),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('$_yards / 100 YARDS',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: widget.game.accent)),
                                    Text('${_secondsLeft}s',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _secondsLeft <= 5 ? LokalTheme.red : primary)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  height: 10,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: LokalTheme.chip(context),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: (_yards / 100.0).clamp(0.0, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: widget.game.accent,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
                            ),
                            child: Column(
                              children: [
                                Text('CATEGORY',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1, color: secondary)),
                                const SizedBox(height: 10),
                                Text(
                                  _category,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: primary),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _running ? 'Name 10 items before time runs out!' : 'Tap Start Drive when ready',
                                  style: TextStyle(fontSize: 14, color: secondary),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          GlassButton.custom(
                            onTap: _running ? _advance10Yards : _startDrive,
                            width: double.infinity,
                            height: 60,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: widget.game.accent,
                            child: Text(
                              _running ? '+10 Yards (Valid Answer!)' : 'Start Drive (${_roundDuration}s)',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: CupertinoColors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
