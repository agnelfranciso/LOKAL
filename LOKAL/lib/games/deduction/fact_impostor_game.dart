import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_deduction.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class FactImpostorGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const FactImpostorGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<FactImpostorGameScreen> createState() => _FactImpostorGameScreenState();
}

class _FactImpostorGameScreenState extends State<FactImpostorGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  Map<String, FactPair> _playerFacts = {};
  late String _impostorId;
  String _phase = 'reveal'; // reveal, discuss, result
  int _revealIdx = 0;
  Map<String, String> _votes = {};
  String _winner = '';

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
    if (mounted && !isHost) setState(() => _players = widget.lanSession!.players);
  }

  void _onReplay() {
    if (isHost) _newRound();
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'vote' && _phase == 'discuss') {
      _votes[pid] = payload['targetId']?.toString() ?? '';
      if (_votes.length >= _players.length) {
        _tally();
      } else {
        _syncLan();
      }
    }
  }

  void _newRound() {
    final pool = List<FactPair>.from(DeductionData.factPairs)..shuffle(_rng);
    _impostorId = _players[_rng.nextInt(_players.length)].id;
    _playerFacts = {};
    for (var i = 0; i < _players.length; i++) {
      _playerFacts[_players[i].id] = pool[i % pool.length];
    }
    _revealIdx = 0;
    _votes = {};
    _winner = '';
    _phase = isLan ? 'discuss' : 'reveal';
    if (isLan) {
      _syncLan();
    } else {
      setState(() {});
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      final pair = _playerFacts[p.id] ?? DeductionData.factPairs.first;
      final isImp = p.id == _impostorId;
      priv[p.id] = {
        'isImpostor': isImp,
        'topic': pair.category,
        'fact': isImp
            ? 'Make up a convincing FAKE fact about "${pair.category}"!'
            : pair.realFact,
      };
    }
    final impTopic = _playerFacts[_impostorId]?.category ?? 'General';
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'category': 'Unique Topics',
        'votes': _votes,
        'winner': _winner,
        'impostorId': _phase == 'result' ? _impostorId : '',
        'impostorTopic': _phase == 'result' ? impTopic : '',
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _tally() {
    final counts = <String, int>{};
    for (final t in _votes.values) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
    String? topId;
    var best = -1;
    for (final e in counts.entries) {
      if (e.value > best) {
        best = e.value;
        topId = e.key;
      }
    }
    if (topId == _impostorId) {
      _winner = 'Fact Impostor Caught!';
      for (final p in _players) {
        if (p.id != _impostorId) p.score += 1;
      }
    } else {
      _winner = 'Fact Impostor Fooled Everyone!';
      _players.firstWhere((p) => p.id == _impostorId).score += 2;
    }
    _phase = 'result';
    if (isLan) _syncLan();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'discuss') : _phase;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Fact Impostor',
              subtitle: 'Everyone gets a topic — one makes up a fake fact',
              accent: widget.game.accent,
              onClose: () async {
                if (isLan) await widget.lanSession!.leaveOrClose();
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
                'reveal' => _buildReveal(primary),
                'discuss' => _buildDiscuss(primary, secondary, card),
                _ => _buildResult(pub),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReveal(Color primary) {
    final p = _players[_revealIdx];
    final pair = _playerFacts[p.id] ?? DeductionData.factPairs.first;
    final isImp = p.id == _impostorId;
    return PassDeviceCurtain(
      player: p,
      instruction: 'Swipe up & hold to see your topic and fact',
      accent: widget.game.accent,
      nextButtonLabel:
          _revealIdx + 1 < _players.length ? 'Hide & Pass' : 'Discuss & Vote',
      revealedContent: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'TOPIC: ${pair.category.toUpperCase()}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: isImp ? LokalTheme.red : widget.game.accent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isImp
                ? 'YOU ARE THE IMPOSTOR!\nMake up a convincing FAKE fact about ${pair.category}!'
                : pair.realFact,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: isImp ? LokalTheme.red : primary,
            ),
          ),
        ],
      ),
      onDone: () {
        if (_revealIdx + 1 < _players.length) {
          setState(() => _revealIdx++);
        } else {
          setState(() => _phase = 'discuss');
        }
      },
    );
  }

  Widget _buildDiscuss(Color primary, Color secondary, Color card) {
    final myFact = isLan ? (widget.lanSession!.privateState['fact']?.toString() ?? '') : '';
    final myTopic = isLan ? (widget.lanSession!.privateState['topic']?.toString() ?? '') : '';
    final isImp = isLan && widget.lanSession!.privateState['isImpostor'] == true;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (isLan) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: (isImp ? LokalTheme.red : widget.game.accent)
                    .withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'TOPIC: ${myTopic.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: isImp ? LokalTheme.red : widget.game.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  myFact,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: isImp ? LokalTheme.red : primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
        Text('Everyone shares their fact! Tap who made up a fake fact:',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: secondary)),
        const SizedBox(height: 12),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                onTap: () {
                  if (isLan) {
                    if (isHost) {
                      _onClientAction(widget.prefs.deviceId, 'vote', {'targetId': p.id});
                    } else {
                      widget.lanSession!.sendAction('vote', {'targetId': p.id});
                    }
                  } else {
                    _votes['group'] = p.id;
                    _tally();
                  }
                },
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(p.name, style: TextStyle(fontWeight: FontWeight.w600, color: primary)),
                trailing: Icon(CupertinoIcons.chevron_right, size: 15, color: secondary),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult(Map<String, dynamic>? pub) {
    final impId = pub != null ? pub['impostorId']?.toString() ?? '' : _impostorId;
    final imp = _players.firstWhere((p) => p.id == impId, orElse: () => _players.first);
    final impTopic = pub != null
        ? pub['impostorTopic']?.toString() ?? ''
        : (_playerFacts[impId]?.category ?? '');
    final win = pub != null ? pub['winner']?.toString() ?? 'Round Over' : _winner;

    return GameEndView(
      title: win,
      subtitle: '${imp.name} was the Fact Impostor (Topic: $impTopic)!',
      accent: widget.game.accent,
      players: _players,
      canReplay: isHost,
      onReplay: () {
        if (isLan) {
          widget.lanSession!.triggerReplay();
        } else {
          _newRound();
        }
      },
      onExit: () async {
        if (isLan) await widget.lanSession!.leaveOrClose();
        if (mounted) Navigator.of(context).pop();
      },
      exitLabel: isLan ? (isHost ? 'Close Room' : 'Leave Room') : 'Exit Game',
    );
  }
}
