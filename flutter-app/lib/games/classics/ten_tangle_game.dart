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

class TenTangleGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const TenTangleGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<TenTangleGameScreen> createState() => _TenTangleGameScreenState();
}

class _TenTangleGameScreenState extends State<TenTangleGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _guesserIdx = 0;
  int _round = 1;
  final int _maxRounds = 4;
  late String _scenario;
  Map<String, int> _secretNumbers = {};
  Map<String, int> _guesses = {};
  String _phase = 'reveal'; // reveal, perform, score, end
  int _passIdx = 0;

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
        _newRound();
      }
    } else {
      _newRound();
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
    if (mounted && !isHost)
      setState(() => _players = widget.lanSession!.players);
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
      }
      _round = 1;
      _guesserIdx = 0;
      _newRound();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit_guesses' && pid == _players[_guesserIdx].id) {
      final raw = (payload['guesses'] as Map?)?.cast<String, dynamic>() ?? {};
      _guesses = raw.map((k, v) => MapEntry(k, (v as num).toInt()));
      _scoreRound();
    }
  }

  void _newRound() {
    _scenario = ClassicsData.tenTangleScenarios[
        _rng.nextInt(ClassicsData.tenTangleScenarios.length)];
    final nums = List<int>.generate(10, (i) => i + 1)..shuffle(_rng);
    _secretNumbers = {};
    _guesses = {};
    var nIdx = 0;
    for (var i = 0; i < _players.length; i++) {
      if (i != _guesserIdx) {
        final numVal = nums[nIdx++ % nums.length];
        _secretNumbers[_players[i].id] = numVal;
        _guesses[_players[i].id] = 5;
      }
    }
    _passIdx = 0;
    while (_passIdx == _guesserIdx && _players.length > 1) {
      _passIdx++;
    }
    _phase = isLan ? 'perform' : 'reveal';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      priv[p.id] = {
        'isGuesser': p.id == _players[_guesserIdx].id,
        'number': _secretNumbers[p.id] ?? 0,
      };
    }
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'round': _round,
        'guesserIdx': _guesserIdx,
        'scenario': _scenario,
        'secretNumbers': _phase == 'score' ? _secretNumbers : <String, int>{},
        'guesses': _guesses,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _scoreRound() {
    final guesser = _players[_guesserIdx];
    for (final entry in _secretNumbers.entries) {
      final guess = _guesses[entry.key] ?? 5;
      final diff = (entry.value - guess).abs();
      if (diff == 0) {
        guesser.score += 3;
        _players.firstWhere((p) => p.id == entry.key).score += 2;
      } else if (diff == 1) {
        guesser.score += 1;
        _players.firstWhere((p) => p.id == entry.key).score += 1;
      }
    }
    _phase = 'score';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _nextRound() {
    if (_round >= _maxRounds) {
      _phase = 'end';
      if (isLan) _syncLan();
      setState(() {});
      return;
    }
    _round++;
    _guesserIdx = (_guesserIdx + 1) % _players.length;
    _newRound();
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase =
        pub != null ? (pub['phase']?.toString() ?? 'perform') : _phase;
    final guesserIdx =
        pub != null ? ((pub['guesserIdx'] as num?)?.toInt() ?? 0) : _guesserIdx;
    final guesser = _players[guesserIdx % _players.length];
    final scenario =
        pub != null ? (pub['scenario']?.toString() ?? '') : _scenario;
    final round = pub != null ? ((pub['round'] as num?)?.toInt() ?? 1) : _round;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Ten Tangle',
              subtitle:
                  'Round $round of $_maxRounds · Guesser: ${guesser.name}',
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
                'reveal' => _buildPassReveal(primary, secondary),
                'perform' => _buildPerform(
                    primary, secondary, card, border, guesser, scenario),
                'score' => _buildScore(primary, secondary, card, border, pub),
                _ => GameEndView(
                    title: 'Ten Tangle Champion!',
                    subtitle: 'Closest 1–10 performances & guesses win.',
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

  Widget _buildPassReveal(Color primary, Color secondary) {
    final p = _players[_passIdx];
    final numVal = _secretNumbers[p.id] ?? 5;
    return PassDeviceCurtain(
      player: p,
      instruction: 'Tap to see your secret 1–10 intensity number',
      accent: widget.game.accent,
      nextButtonLabel: 'Hide & Pass',
      revealedContent: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$numVal / 10',
              style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  color: widget.game.accent)),
          const SizedBox(height: 8),
          Text('1 = Horrible/Awkward · 10 = Absolute Perfection',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: secondary)),
        ],
      ),
      onDone: () {
        var next = _passIdx + 1;
        while (next < _players.length && next == _guesserIdx) {
          next++;
        }
        if (next < _players.length) {
          setState(() => _passIdx = next);
        } else {
          setState(() => _phase = 'perform');
        }
      },
    );
  }

  Widget _buildPerform(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Player guesser,
    String scenario,
  ) {
    final iAmGuesser = !isLan || guesser.id == widget.prefs.deviceId;
    final myNum = isLan
        ? ((widget.lanSession!.privateState['number'] as num?)?.toInt() ?? 0)
        : 0;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text('SCENARIO',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.game.accent)),
              const SizedBox(height: 8),
              Text(scenario,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: primary)),
              if (isLan && !iAmGuesser && myNum > 0) ...[
                const SizedBox(height: 14),
                Text('Your Secret Intensity: $myNum / 10',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LokalTheme.orange)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (iAmGuesser) ...[
          Text(
              '${guesser.name}, guess each player’s 1–10 number after they act:',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: secondary)),
          const SizedBox(height: 12),
          for (final p in _players)
            if (p.id != guesser.id)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        PlayerAvatar(player: p, size: 32),
                        const SizedBox(width: 10),
                        Text(p.name,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: primary)),
                        const Spacer(),
                        Text('${_guesses[p.id] ?? 5}',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: widget.game.accent)),
                      ],
                    ),
                    GlassSlider(
                      value: (_guesses[p.id] ?? 5).toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      onChanged: (v) =>
                          setState(() => _guesses[p.id] = v.round()),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 14),
          GlassButton.custom(
            onTap: () {
              if (isLan && !isHost) {
                widget.lanSession!
                    .sendAction('submit_guesses', {'guesses': _guesses});
              } else {
                _scoreRound();
              }
            },
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text('Lock In Guesses',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.white)),
          ),
        ] else
          Text(
              'Act out the scenario at your secret level! ${guesser.name} is guessing…',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: secondary)),
      ],
    );
  }

  Widget _buildScore(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final secrets = pub != null
        ? ((pub['secretNumbers'] as Map?)?.cast<String, dynamic>() ?? {})
        : _secretNumbers;
    final guesses = pub != null
        ? ((pub['guesses'] as Map?)?.cast<String, dynamic>() ?? {})
        : _guesses;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Round $_round Results',
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, color: primary)),
        const SizedBox(height: 12),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              if (secrets.containsKey(p.id))
                GlassListTile(
                  leading: PlayerAvatar(player: p, size: 36),
                  title: Text(p.name, style: TextStyle(color: primary)),
                  subtitle: Text(
                    'Secret: ${secrets[p.id]} · Guessed: ${guesses[p.id] ?? 5}',
                    style: TextStyle(fontSize: 13, color: secondary),
                  ),
                  trailing: Text('${p.score} pts',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: widget.game.accent)),
                ),
          ],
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
              _round >= _maxRounds ? 'Final Results' : 'Next Round',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white),
            ),
          ),
      ],
    );
  }
}
