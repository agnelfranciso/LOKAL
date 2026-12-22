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

class FakeStoryGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const FakeStoryGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<FakeStoryGameScreen> createState() => _FakeStoryGameScreenState();
}

class _FakeStoryGameScreenState extends State<FakeStoryGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _tellerIdx = 0;
  int _round = 1;
  bool _isLie = false;
  String _prompt = '';
  String _phase = 'peek'; // peek (pass&play), tell, result, end
  Map<String, String> _votes = {}; // 'TRUTH' or 'LIE'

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
      _tellerIdx = 0;
      _newRound();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'vote' && _phase == 'tell' && pid != _players[_tellerIdx].id) {
      _votes[pid] = payload['choice']?.toString() ?? 'TRUTH';
      if (_votes.length >= _players.length - 1) {
        _tally();
      } else {
        _sync();
      }
    }
  }

  void _newRound() {
    _isLie = _rng.nextBool();
    _prompt = ClassicsData
        .fakeStoryPrompts[_rng.nextInt(ClassicsData.fakeStoryPrompts.length)];
    _votes = {};
    _phase = isLan ? 'tell' : 'peek';
    if (isLan) {
      _sync();
    } else {
      setState(() {});
    }
  }

  void _tally() {
    final correct = _isLie ? 'LIE' : 'TRUTH';
    var fooled = 0;
    for (final e in _votes.entries) {
      if (e.value == correct) {
        final idx = _players.indexWhere((p) => p.id == e.key);
        if (idx >= 0) _players[idx].score += 1;
      } else {
        fooled++;
      }
    }
    _players[_tellerIdx].score += fooled;
    _phase = 'result';
    if (isLan) _sync();
    setState(() {});
  }

  void _resolveLocalVote(String groupGuess) {
    final correct = _isLie ? 'LIE' : 'TRUTH';
    if (groupGuess == correct) {
      for (var i = 0; i < _players.length; i++) {
        if (i != _tellerIdx) _players[i].score += 1;
      }
    } else {
      _players[_tellerIdx].score += 2;
    }
    _votes = {'group': groupGuess};
    _phase = 'result';
    setState(() {});
  }

  void _next() {
    if (_round >= _players.length) {
      _phase = 'end';
      if (isLan) _sync();
      setState(() {});
    } else {
      _round++;
      _tellerIdx = (_tellerIdx + 1) % _players.length;
      _newRound();
    }
  }

  void _sync() {
    if (!isLan || !isHost) return;
    final tellerId = _players[_tellerIdx].id;
    final priv = <String, Map<String, dynamic>>{
      tellerId: {
        'isLie': _isLie,
        'prompt': _prompt,
      },
    };
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'round': _round,
        'tellerIdx': _tellerIdx,
        'votes': _votes,
        'revealedLie': _phase == 'result' ? _isLie : null,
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

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'tell') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? 1) : _round;
    final tellerIdx =
        pub != null ? ((pub['tellerIdx'] as num?)?.toInt() ?? 0) : _tellerIdx;
    final teller = _players[tellerIdx % _players.length];
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;
    final revealedLie = pub != null ? (pub['revealedLie'] == true) : _isLie;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Fake Story',
              subtitle: 'Round $round of ${_players.length} · ${teller.name}',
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
                    title: 'Master Storyteller!',
                    subtitle: 'Best bluffs & sharpest lie detectors win.',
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
                    exitLabel: isLan
                        ? (isHost ? 'Close Room' : 'Leave Room')
                        : 'Exit Game',
                  ),
                'peek' => PassDeviceCurtain(
                    player: teller,
                    instruction:
                        'Swipe up & hold to see if you must tell a TRUTH or LIE',
                    accent: widget.game.accent,
                    nextButtonLabel: 'Hide & Tell Story',
                    revealedContent: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isLie ? 'TELL A LIE!' : 'TELL THE TRUTH!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: _isLie ? LokalTheme.red : LokalTheme.green,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _prompt,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                    onDone: () => setState(() => _phase = 'tell'),
                  ),
                'result' => LayoutBuilder(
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
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: card,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: (revealedLie
                                          ? LokalTheme.red
                                          : LokalTheme.green)
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    revealedLie
                                        ? 'IT WAS A LIE!'
                                        : 'IT WAS THE TRUTH!',
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: revealedLie
                                          ? LokalTheme.red
                                          : LokalTheme.green,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Prompt: $_prompt',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 14.5, color: secondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (isHost)
                              GlassButton.custom(
                                onTap: _next,
                                width: double.infinity,
                                height: 52,
                                shape: LokalTheme.btnShape,
                                style: GlassButtonStyle.prominent,
                                tintColor: widget.game.accent,
                                child: Text(
                                  round >= _players.length
                                      ? 'Final Scores'
                                      : 'Next Storyteller',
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
                  ),
                _ => _buildTell(primary, secondary, card, teller, votes),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTell(
    Color primary,
    Color secondary,
    Color card,
    Player teller,
    Map<String, dynamic> votes,
  ) {
    final iAmTeller = isLan && teller.id == widget.prefs.deviceId;
    final iVoted = isLan && votes.containsKey(widget.prefs.deviceId);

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
              PlayerAvatar(player: teller, size: 60),
              const SizedBox(height: 12),
              Text(
                '${teller.name} is Telling a Story!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: primary),
              ),
              const SizedBox(height: 16),
              if (iAmTeller) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: (widget.lanSession!.privateState['isLie'] == true
                              ? LokalTheme.red
                              : LokalTheme.green)
                          .withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.lanSession!.privateState['isLie'] == true
                            ? 'YOUR ASSIGNMENT: TELL A LIE!'
                            : 'YOUR ASSIGNMENT: TELL THE TRUTH!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: widget.lanSession!.privateState['isLie'] == true
                              ? LokalTheme.red
                              : LokalTheme.green,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.lanSession!.privateState['prompt']?.toString() ??
                            '',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Waiting for listeners to vote (${votes.length}/${_players.length - 1})…',
                  style: TextStyle(fontSize: 13.5, color: secondary),
                ),
              ] else if (isLan && iVoted) ...[
                Text(
                  'Vote submitted! Waiting for others (${votes.length}/${_players.length - 1})…',
                  style: TextStyle(fontSize: 14.5, color: secondary),
                ),
              ] else ...[
                Text(
                  isLan
                      ? 'Listen carefully, ask questions, then vote:'
                      : 'Listen to ${teller.name}’s story, cross-examine them, then lock in the group verdict:',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14.5, color: secondary),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: GlassButton.custom(
                        onTap: () {
                          if (!isLan) {
                            _resolveLocalVote('TRUTH');
                          } else if (isHost) {
                            _onClientAction(widget.prefs.deviceId, 'vote',
                                {'choice': 'TRUTH'});
                          } else {
                            widget.lanSession!
                                .sendAction('vote', {'choice': 'TRUTH'});
                          }
                        },
                        height: 54,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.prominent,
                        tintColor: LokalTheme.green,
                        child: const Text('TRUTH',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: CupertinoColors.white)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GlassButton.custom(
                        onTap: () {
                          if (!isLan) {
                            _resolveLocalVote('LIE');
                          } else if (isHost) {
                            _onClientAction(widget.prefs.deviceId, 'vote',
                                {'choice': 'LIE'});
                          } else {
                            widget.lanSession!
                                .sendAction('vote', {'choice': 'LIE'});
                          }
                        },
                        height: 54,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.prominent,
                        tintColor: LokalTheme.red,
                        child: const Text('LIE',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: CupertinoColors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
