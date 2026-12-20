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

class _ScaleSpectrum {
  final String left;
  final String right;
  const _ScaleSpectrum(this.left, this.right);
}

class OnAScaleGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const OnAScaleGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<OnAScaleGameScreen> createState() => _OnAScaleGameScreenState();
}

class _OnAScaleGameScreenState extends State<OnAScaleGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _psychicIdx = 0;
  int _round = 1;
  int get _maxRounds => _players.length.clamp(3, 6);
  late _ScaleSpectrum _spectrum;
  int _target = 5;
  double _guess = 5.0;
  String _phase = 'peek'; // peek, guess, reveal, end

  static const _spectrums = [
    _ScaleSpectrum('Cold', 'Hot'),
    _ScaleSpectrum('Harmless', 'Dangerous'),
    _ScaleSpectrum('Cheap', 'Luxury'),
    _ScaleSpectrum('Underrated', 'Overrated'),
    _ScaleSpectrum('Green Flag', 'Red Flag'),
    _ScaleSpectrum('Quiet', 'Loud'),
    _ScaleSpectrum('Normal Pet', 'Weird Pet'),
    _ScaleSpectrum('Snack', 'Full Meal'),
    _ScaleSpectrum('Boring Job', 'Dream Job'),
    _ScaleSpectrum('Easy to Lose', 'Impossible to Lose'),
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
        _dealScale();
      }
    } else {
      _dealScale();
    }
  }

  @override
  void dispose() {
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
      _psychicIdx = 0;
      _dealScale();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'lock_guess' && _phase == 'guess') {
      final g = (payload['guess'] as num?)?.toInt() ?? 5;
      _guess = g.toDouble();
      _revealResult();
    }
  }

  void _dealScale() {
    _spectrum = _spectrums[_rng.nextInt(_spectrums.length)];
    _target = _rng.nextInt(10) + 1;
    _guess = 5.0;
    _phase = isLan ? 'guess' : 'peek';
    if (isLan) {
      _syncLan();
    } else {
      setState(() {});
    }
  }

  void _revealResult() {
    final diff = (_guess.round() - _target).abs();
    final pts = diff == 0 ? 3 : (diff == 1 ? 2 : (diff == 2 ? 1 : 0));
    if (pts > 0) {
      for (var i = 0; i < _players.length; i++) {
        _players[i].score += pts;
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
      _psychicIdx = (_psychicIdx + 1) % _players.length;
      _dealScale();
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final psychicId = _players[_psychicIdx].id;
    final priv = <String, Map<String, dynamic>>{
      psychicId: {'target': _target},
    };
    widget.lanSession!.pushState(
      {
        'round': _round,
        'psychicIdx': _psychicIdx,
        'left': _spectrum.left,
        'right': _spectrum.right,
        'guess': _guess.round(),
        'phase': _phase,
        'revealedTarget': _phase == 'reveal' ? _target : null,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'guess') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final psychicIdx = pub != null
        ? ((pub['psychicIdx'] as num?)?.toInt() ?? _psychicIdx)
        : _psychicIdx;
    final psychic = _players[psychicIdx % _players.length];
    final left = pub != null ? (pub['left']?.toString() ?? '') : _spectrum.left;
    final right =
        pub != null ? (pub['right']?.toString() ?? '') : _spectrum.right;
    final target = pub != null
        ? ((pub['revealedTarget'] as num?)?.toInt() ?? _target)
        : _target;
    final guessVal =
        pub != null ? ((pub['guess'] as num?)?.toInt() ?? 5) : _guess.round();

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'On A Scale',
              subtitle: 'Round $round of $_maxRounds · Clue: ${psychic.name}',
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
                    title: 'Mind Readers!',
                    subtitle: 'Wavelengths aligned.',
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
                'peek' => PassDeviceCurtain(
                    player: psychic,
                    instruction:
                        'Swipe up & hold to see your secret 1–10 target',
                    accent: widget.game.accent,
                    nextButtonLabel: 'Give Clue & Let Group Guess',
                    revealedContent: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$left (1)  —  $right (10)',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: secondary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$_target / 10',
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: widget.game.accent,
                          ),
                        ),
                      ],
                    ),
                    onDone: () => setState(() => _phase = 'guess'),
                  ),
                'reveal' => _buildReveal(
                    primary, secondary, card, border, left, right, target, guessVal, round),
                _ => _buildGuess(
                    primary, secondary, card, border, psychic, left, right),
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
    Color border,
    Player psychic,
    String left,
    String right,
  ) {
    final iAmPsychic = isLan && psychic.id == widget.prefs.deviceId;
    final myTarget =
        isLan ? (widget.lanSession!.privateState['target']?.toString() ?? '') : '';

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('1 · $left',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: primary)),
                        Text('$right · 10',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: primary)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (iAmPsychic) ...[
                      Text(
                        'Your Target: $myTarget / 10',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: widget.game.accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Give a 1-phrase clue aloud! Do not say the number.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13.5, color: secondary),
                      ),
                    ] else ...[
                      Text(
                        '${_guess.round()} / 10',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: widget.game.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoSlider(
                          value: _guess,
                          min: 1,
                          max: 10,
                          divisions: 9,
                          activeColor: widget.game.accent,
                          onChanged: (v) {
                            if (v.round() != _guess.round() &&
                                widget.prefs.hapticsEnabled) {
                              HapticFeedback.selectionClick();
                            }
                            setState(() => _guess = v);
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (!iAmPsychic)
                GlassButton.custom(
                  onTap: () {
                    if (isLan && !isHost) {
                      widget.lanSession!.sendAction(
                          'lock_guess', {'guess': _guess.round()});
                    } else {
                      _revealResult();
                    }
                  },
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: const Text(
                    'Lock In Group Guess',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    String left,
    String right,
    int target,
    int guessVal,
    int round,
  ) {
    final diff = (guessVal - target).abs();
    final pts = diff == 0 ? 3 : (diff == 1 ? 2 : (diff == 2 ? 1 : 0));

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Text('$left (1)  —  $right (10)',
                        style: TextStyle(fontSize: 13.5, color: secondary)),
                    const SizedBox(height: 12),
                    Text(
                      'Target: $target   ·   Guess: $guessVal',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pts == 3
                          ? 'BULLSEYE! (+3 pts)'
                          : (pts > 0
                              ? 'Close! (+$pts pts)'
                              : 'Missed by $diff (0 pts)'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: pts > 0 ? LokalTheme.green : LokalTheme.orange,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (isHost)
                GlassButton.custom(
                  onTap: _nextRound,
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: Text(
                    round >= _maxRounds ? 'Final Scores' : 'Next Round',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
