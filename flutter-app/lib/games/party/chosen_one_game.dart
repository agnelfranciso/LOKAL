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

class ChosenOneGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const ChosenOneGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<ChosenOneGameScreen> createState() => _ChosenOneGameScreenState();
}

class _ChosenOneGameScreenState extends State<ChosenOneGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 6;
  String _prophecy = '';
  String _chosenId = '';
  String _phase = 'vote'; // vote, crown, end
  Map<String, String> _votes = {};

  static const _prophecies = [
    'Who would survive longest in a zombie apocalypse? The Chosen One gets +2 pts!',
    'Who is most likely to accidentally text the wrong group chat? Crown them!',
    'Who would talk their way out of a speeding ticket? The Chosen One wins the round!',
    'Who has the best poker face in the room right now?',
    'Who would be the first to adopt 7 stray cats?',
    'Who would win a reality TV show without trying?',
    'Who is most likely to forget why they walked into a room?',
    'Who would be the coolest superhero sidekick?',
    'Who would survive a week without their phone best?',
    'Who always orders the weirdest thing on the menu?',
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
        _newProphecy();
      }
    } else {
      _newProphecy();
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
      _newProphecy();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'vote' && _phase == 'vote') {
      final target = payload['targetId']?.toString() ?? '';
      if (target.isEmpty) return;
      _votes[pid] = target;
      if (_votes.length >= _players.length) {
        _tally();
      } else {
        _syncLan();
      }
    }
  }

  void _newProphecy() {
    _prophecy = _prophecies[_rng.nextInt(_prophecies.length)];
    _votes = {};
    _chosenId = '';
    _phase = 'vote';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _tally() {
    final counts = <String, int>{};
    for (final v in _votes.values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    var best = -1;
    String? winnerId;
    for (final e in counts.entries) {
      if (e.value > best) {
        best = e.value;
        winnerId = e.key;
      }
    }
    if (winnerId != null) {
      _crown(winnerId);
    }
  }

  void _crown(String id) {
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    _chosenId = id;
    final idx = _players.indexWhere((p) => p.id == id);
    if (idx >= 0) _players[idx].score += 1;
    _phase = 'crown';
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
      _newProphecy();
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    widget.lanSession!.pushState(
      {
        'round': _round,
        'prophecy': _prophecy,
        'phase': _phase,
        'chosenId': _chosenId,
        'votes': _votes,
      },
      updatedPlayers: _players,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'vote') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final prophecy =
        pub != null ? (pub['prophecy']?.toString() ?? '') : _prophecy;
    final chosenId =
        pub != null ? (pub['chosenId']?.toString() ?? '') : _chosenId;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;

    final chosen = _players.firstWhere((p) => p.id == chosenId,
        orElse: () => _players.first);

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'The Chosen One',
              subtitle: 'Prophecy $round of $_maxRounds',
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
                    title: 'The Chosen One Crowned!',
                    subtitle: 'Most prophecies fulfilled.',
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
                'crown' => LayoutBuilder(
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
                            PlayerAvatar(player: chosen, size: 74),
                            const SizedBox(height: 14),
                            Text(
                              '${chosen.name} is The Chosen One!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '+1 Point Awarded',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: widget.game.accent,
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (isHost)
                              GlassButton.custom(
                                onTap: _nextRound,
                                width: double.infinity,
                                height: 52,
                                shape: LokalTheme.btnShape,
                                style: GlassButtonStyle.prominent,
                                tintColor: widget.game.accent,
                                child: Text(
                                  round >= _maxRounds
                                      ? 'Final Standings'
                                      : 'Next Prophecy',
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
                _ => ListView(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                              color: widget.game.accent.withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'THE PROPHECY',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: widget.game.accent,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              prophecy,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isLan && votes.containsKey(widget.prefs.deviceId)
                            ? 'Vote locked! Waiting for others (${votes.length}/${_players.length})'
                            : 'Tap who should be The Chosen One:',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: secondary),
                      ),
                      const SizedBox(height: 10),
                      GlassGroupedSection(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        margin: EdgeInsets.zero,
                        children: [
                          for (final p in _players)
                            GlassListTile(
                              onTap: isLan &&
                                      votes.containsKey(widget.prefs.deviceId)
                                  ? null
                                  : () {
                                      if (isLan) {
                                        if (isHost) {
                                          _onClientAction(widget.prefs.deviceId,
                                              'vote', {'targetId': p.id});
                                        } else {
                                          widget.lanSession!.sendAction(
                                              'vote', {'targetId': p.id});
                                        }
                                      } else {
                                        _crown(p.id);
                                      }
                                    },
                              leading: PlayerAvatar(player: p, size: 36),
                              title: Text(p.name,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: primary)),
                              trailing: Icon(CupertinoIcons.chevron_right,
                                  size: 15, color: secondary),
                            ),
                        ],
                      ),
                    ],
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
