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

int nextHotBombFuseSeconds(
  Random random, {
  required bool previousFuseWasShort,
}) {
  final seconds = 5 + random.nextInt(26);
  if (previousFuseWasShort && seconds <= 10) {
    return 11 + random.nextInt(20);
  }
  return seconds;
}

class HotBombGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const HotBombGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<HotBombGameScreen> createState() => _HotBombGameScreenState();
}

class _HotBombGameScreenState extends State<HotBombGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _activeIdx = 0;
  String _category = '';
  bool _running = false;
  bool _exploded = false;
  bool _gameOver = false;
  int _msLeft = 0;
  int _totalMs = 1;
  int _previousFuseSeconds = 0;
  Timer? _tickTimer;

  bool get isDuel => widget.game.id == 'hot_bomb_duel';

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith(lives: 3)).toList();
    _startRound();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  void _startRound() {
    _tickTimer?.cancel();
    if (_players[_activeIdx].lives <= 0) {
      for (var offset = 1; offset <= _players.length; offset++) {
        final next = (_activeIdx + offset) % _players.length;
        if (_players[next].lives > 0) {
          _activeIdx = next;
          break;
        }
      }
    }
    final categories =
        widget.prefs.resolveWords('hot_bomb', PartyData.hotBombCategories);
    _category = categories[_rng.nextInt(categories.length)];
    _previousFuseSeconds = nextHotBombFuseSeconds(
      _rng,
      previousFuseWasShort:
          _previousFuseSeconds <= 10 && _previousFuseSeconds > 0,
    );
    _totalMs = _previousFuseSeconds * 1000;
    _msLeft = _totalMs;
    _running = true;
    _exploded = false;

    _tickTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || !_running) return;
      _msLeft -= 250;
      if (_msLeft <= 0) {
        _explode();
      } else {
        // Accelerate haptic ticks as bomb gets closer
        final ratio = _msLeft / _totalMs;
        if (widget.prefs.hapticsEnabled &&
            (ratio < 0.25 || _msLeft % 1000 == 0)) {
          HapticFeedback.selectionClick();
        }
        setState(() {});
      }
    });
    setState(() {});
  }

  void _explode() {
    _tickTimer?.cancel();
    _running = false;
    _exploded = true;
    if (widget.prefs.hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
    final loser = _players[_activeIdx];
    loser.lives = (loser.lives - 1).clamp(0, 99);
    if (loser.lives == 0) {
      _gameOver = true;
      final mostLives = _players.map((p) => p.lives).reduce(max);
      for (final p in _players) {
        if (p.lives == mostLives) p.score += 1;
      }
    }
    setState(() {});
  }

  void _passBomb() {
    if (!_running || _exploded) return;
    if (widget.prefs.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    setState(() {
      var next = (_activeIdx + 1) % _players.length;
      while (_players[next].lives <= 0 && next != _activeIdx) {
        next = (next + 1) % _players.length;
      }
      _activeIdx = next;
    });
  }

  void _replay() {
    for (final p in _players) {
      p.lives = 3;
    }
    _activeIdx = 0;
    _previousFuseSeconds = 0;
    _gameOver = false;
    _startRound();
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final mostLives = _players.map((p) => p.lives).reduce(max);
    final winners = _players.where((p) => p.lives == mostLives).toList();

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: widget.game.title,
              subtitle:
                  isDuel ? 'Face-to-Face Split Screen' : 'Pass before it blows',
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
              child: _gameOver
                  ? GameEndView(
                      title: winners.length == 1
                          ? '${winners.first.name} Wins!'
                          : 'It’s a Tie!',
                      subtitle:
                          'Most lives left: $mostLives (${winners.map((p) => p.name).join(', ')}).',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: _replay,
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : (isDuel
                      ? _buildDuel(primary, secondary, card, border)
                      : _buildStandard(primary, secondary, card, border)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandard(
      Color primary, Color secondary, Color card, Color border) {
    final current = _players[_activeIdx];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Lives row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _players.length; i++)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: i == _activeIdx
                          ? widget.game.accent.withValues(alpha: 0.2)
                          : card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: i == _activeIdx ? widget.game.accent : border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_players[i].name} · ',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _players[i].lives > 0 ? primary : secondary,
                          ),
                        ),
                        for (var l = 0; l < _players[i].lives; l++)
                          const Icon(CupertinoIcons.heart_fill,
                              size: 13, color: LokalTheme.red),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: _exploded ? LokalTheme.red.withValues(alpha: 0.18) : card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: _exploded
                    ? LokalTheme.red
                    : widget.game.accent.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  _exploded
                      ? CupertinoIcons.burst_fill
                      : CupertinoIcons.flame_fill,
                  size: 64,
                  color: _exploded ? LokalTheme.red : widget.game.accent,
                ),
                const SizedBox(height: 14),
                Text(
                  _exploded ? 'BOOM! ${current.name} loses a life!' : _category,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: _exploded ? LokalTheme.red : primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _exploded
                      ? '${current.lives} ${current.lives == 1 ? "life" : "lives"} remaining'
                      : 'Holding bomb: ${current.name}',
                  style: TextStyle(fontSize: 15, color: secondary),
                ),
              ],
            ),
          ),
          const Spacer(),
          GlassButton.custom(
            onTap: _exploded ? _startRound : _passBomb,
            width: double.infinity,
            height: 60,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: _exploded ? LokalTheme.blue : widget.game.accent,
            child: Text(
              _exploded ? 'Next Round' : 'Answer & Pass Bomb',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDuel(Color primary, Color secondary, Color card, Color border) {
    final p1 = _players[0];
    final p2 = _players[1];

    Widget half(Player p, int idx, bool rotated) {
      final isMine = _activeIdx == idx;
      final content = GestureDetector(
        onTap: () {
          if (_exploded) {
            _startRound();
          } else if (isMine) {
            _passBomb();
          }
        },
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _exploded && isMine
                ? LokalTheme.red.withValues(alpha: 0.2)
                : (isMine ? widget.game.accent.withValues(alpha: 0.18) : card),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isMine ? widget.game.accent : border,
              width: isMine ? 1.5 : 0.8,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${p.name} · ',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  for (var l = 0; l < p.lives; l++)
                    const Padding(
                      padding: EdgeInsets.only(right: 2),
                      child: Icon(CupertinoIcons.heart_fill,
                          size: 15, color: LokalTheme.red),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _exploded
                    ? (isMine
                        ? 'BOOM! Tap for Next Round'
                        : 'SAFE! Tap to Continue')
                    : (isMine ? _category : 'Opponent’s Turn…'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isMine ? 22 : 16,
                  fontWeight: FontWeight.w700,
                  color: isMine ? primary : secondary,
                ),
              ),
              if (!_exploded && isMine) ...[
                const SizedBox(height: 8),
                Text(
                  'Say an answer & TAP HERE to lob!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: widget.game.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
      return rotated ? RotatedBox(quarterTurns: 2, child: content) : content;
    }

    return Column(
      children: [
        Expanded(child: half(p2, 1, true)),
        Expanded(child: half(p1, 0, false)),
      ],
    );
  }
}
