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

/// LAN-only game: Fake Story
class FakeStoryGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const FakeStoryGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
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
  String _phase = 'tell'; // tell, result, end
  Map<String, String> _votes = {}; // 'TRUTH' or 'LIE'

  bool get isHost => widget.lanSession.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    widget.lanSession.addListener(_onLan);
    widget.lanSession.onGameReplayed = _onReplay;
    widget.lanSession.onRoomEnded = (_) {
      if (mounted) Navigator.of(context).pop();
    };
    if (isHost) {
      widget.lanSession.onHostReceivedAction = _onClientAction;
      _newRound();
    }
  }

  @override
  void dispose() {
    widget.lanSession.removeListener(_onLan);
    if (widget.lanSession.onGameReplayed == _onReplay) {
      widget.lanSession.onGameReplayed = null;
    }
    super.dispose();
  }

  void _onLan() {
    if (mounted && !isHost) setState(() => _players = widget.lanSession.players);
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

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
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
    _phase = 'tell';
    _sync();
  }

  void _tally() {
    final correct = _isLie ? 'LIE' : 'TRUTH';
    var fooled = 0;
    for (final e in _votes.entries) {
      if (e.value == correct) {
        _players.firstWhere((p) => p.id == e.key).score += 1;
      } else {
        fooled++;
      }
    }
    _players[_tellerIdx].score += fooled;
    _phase = 'result';
    _sync();
  }

  void _next() {
    if (_round >= _players.length) {
      _phase = 'end';
      _sync();
    } else {
      _round++;
      _tellerIdx = (_tellerIdx + 1) % _players.length;
      _newRound();
    }
  }

  void _sync() {
    if (!isHost) return;
    final tellerId = _players[_tellerIdx].id;
    final priv = <String, Map<String, dynamic>>{
      tellerId: {
        'isLie': _isLie,
        'prompt': _prompt,
      },
    };
    widget.lanSession.pushState(
      {
        'phase': _phase,
        'round': _round,
        'tellerIdx': _tellerIdx,
        'votes': _votes,
        'wasLie': _phase == 'result' ? _isLie : false,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);

    final pub = isHost ? null : widget.lanSession.publicState;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'tell') : _phase;
    final tellerIdx = pub != null ? ((pub['tellerIdx'] as num?)?.toInt() ?? 0) : _tellerIdx;
    final teller = _players[tellerIdx % _players.length];
    final iAmTeller = teller.id == widget.prefs.deviceId;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;
    final wasLie = pub != null ? (pub['wasLie'] == true) : _isLie;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Fake Story',
              subtitle: 'Storyteller: ${teller.name}',
              accent: widget.game.accent,
              onClose: () async {
                await widget.lanSession.leaveOrClose();
                if (context.mounted) Navigator.of(context).pop();
              },
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: switch (phase) {
                'tell' => Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PlayerAvatar(player: teller, size: 64),
                        const SizedBox(height: 12),
                        if (iAmTeller) ...[
                          Builder(builder: (_) {
                            final priv = widget.lanSession.privateState;
                            final lie = priv['isLie'] == true;
                            final prompt = priv['prompt']?.toString() ?? _prompt;
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: card,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: lie ? LokalTheme.red : LokalTheme.green,
                                    width: 1.4),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    lie ? 'TELL A CONVINCING LIE!' : 'TELL THE TRUTH!',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: lie ? LokalTheme.red : LokalTheme.green,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(prompt,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 17, color: primary)),
                                ],
                              ),
                            );
                          }),
                          if (isHost) ...[
                            const SizedBox(height: 20),
                            GlassButton.custom(
                              onTap: _tally,
                              width: double.infinity,
                              height: 50,
                              shape: LokalTheme.btnShape,
                              style: GlassButtonStyle.filled,
                              tintColor: widget.game.accent,
                              child: Text('Reveal Results (${votes.length}/${_players.length - 1})',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600, color: widget.game.accent)),
                            ),
                          ],
                        ] else ...[
                          Text(
                            'Listen to ${teller.name}’s story, interrogate them, then vote:',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: secondary),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: GlassButton.custom(
                                  onTap: () {
                                    if (isHost) {
                                      _onClientAction(
                                          widget.prefs.deviceId, 'vote', {'choice': 'TRUTH'});
                                    } else {
                                      widget.lanSession
                                          .sendAction('vote', {'choice': 'TRUTH'});
                                    }
                                  },
                                  height: 54,
                                  shape: LokalTheme.btnShape,
                                  style: GlassButtonStyle.prominent,
                                  tintColor: LokalTheme.green,
                                  child: const Text('TRUTH',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: CupertinoColors.white)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GlassButton.custom(
                                  onTap: () {
                                    if (isHost) {
                                      _onClientAction(
                                          widget.prefs.deviceId, 'vote', {'choice': 'LIE'});
                                    } else {
                                      widget.lanSession
                                          .sendAction('vote', {'choice': 'LIE'});
                                    }
                                  },
                                  height: 54,
                                  shape: LokalTheme.btnShape,
                                  style: GlassButtonStyle.prominent,
                                  tintColor: LokalTheme.red,
                                  child: const Text('LIE',
                                      style: TextStyle(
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
                'result' => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          wasLie ? 'IT WAS A LIE!' : 'IT WAS THE TRUTH!',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: wasLie ? LokalTheme.red : LokalTheme.green,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('Scores updated for every fooled player & sharp detective!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, color: secondary)),
                        const SizedBox(height: 24),
                        if (isHost)
                          GlassButton.custom(
                            onTap: _next,
                            width: double.infinity,
                            height: 52,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: widget.game.accent,
                            child: Text(
                              _round >= _players.length
                                  ? 'Final Leaderboard'
                                  : 'Next Storyteller',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                _ => GameEndView(
                    title: 'Master Storyteller!',
                    subtitle: 'Best bluffer & lie detector wins.',
                    accent: widget.game.accent,
                    players: _players,
                    canReplay: isHost,
                    onReplay: () => widget.lanSession.triggerReplay(),
                    onExit: () async {
                      await widget.lanSession.leaveOrClose();
                      if (mounted) Navigator.of(context).pop();
                    },
                    exitLabel: isHost ? 'Close Room' : 'Leave Room',
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
