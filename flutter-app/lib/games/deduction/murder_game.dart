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

class MurderGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const MurderGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<MurderGameScreen> createState() => _MurderGameScreenState();
}

class _MurderGameScreenState extends State<MurderGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  late String _murdererId;
  late String _detectiveId;
  String _phase = 'reveal'; // reveal, active, accuse, result
  int _revealIdx = 0;
  int _accusationsLeft = 2;
  String _winner = '';

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith(isAlive: true)).toList();
    if (isLan) {
      widget.lanSession!.addListener(_onLan);
      widget.lanSession!.onGameReplayed = _onReplay;
      widget.lanSession!.onRoomEnded = (_) {
        if (mounted) Navigator.of(context).pop();
      };
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _onClientAction;
        _deal();
      }
    } else {
      _deal();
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
    if (isHost) _deal();
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'eliminated') {
      final p = _players.firstWhere((x) => x.id == pid, orElse: () => _players.first);
      if (p.id == _murdererId) return;
      p.isAlive = false;
      _checkMurdererWin();
    } else if (action == 'accuse' && pid == _detectiveId) {
      final targetId = payload['targetId']?.toString() ?? '';
      _handleAccusation(targetId);
    }
  }

  void _deal() {
    for (final p in _players) {
      p.isAlive = true;
    }
    final s = List<Player>.from(_players)..shuffle(_rng);
    _murdererId = s[0].id;
    _detectiveId = s[1].id;
    _accusationsLeft = 2;
    _revealIdx = 0;
    _winner = '';
    _phase = isLan ? 'active' : 'reveal';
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
      final role = p.id == _murdererId
          ? 'Murderer'
          : (p.id == _detectiveId ? 'Detective' : 'Citizen');
      priv[p.id] = {'role': role};
    }
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'accusationsLeft': _accusationsLeft,
        'winner': _winner,
        'murdererId': _phase == 'result' ? _murdererId : '',
        'detectiveId': _detectiveId,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _checkMurdererWin() {
    final alive = _players.where((p) => p.isAlive).length;
    if (alive <= 2) {
      _winner = 'Murderer Wins!';
      _players.firstWhere((p) => p.id == _murdererId).score += 2;
      _phase = 'result';
    }
    if (isLan) _syncLan();
    setState(() {});
  }

  void _handleAccusation(String targetId) {
    if (targetId == _murdererId) {
      _winner = 'Detective Caught the Murderer!';
      _players.firstWhere((p) => p.id == _detectiveId).score += 2;
      for (final p in _players) {
        if (p.id != _murdererId && p.id != _detectiveId) p.score += 1;
      }
      _phase = 'result';
    } else {
      _accusationsLeft--;
      if (_accusationsLeft <= 0) {
        _winner = 'Murderer Escaped!';
        _players.firstWhere((p) => p.id == _murdererId).score += 2;
        _phase = 'result';
      }
    }
    if (isLan) _syncLan();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'active') : _phase;
    final accLeft = pub != null ? ((pub['accusationsLeft'] as num?)?.toInt() ?? 2) : _accusationsLeft;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Murder',
              subtitle: 'Wink-Murder Whodunit',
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
                'reveal' => _buildReveal(primary, secondary),
                'active' => _buildActive(primary, secondary, card, border, accLeft, pub),
                _ => _buildResult(pub),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReveal(Color primary, Color secondary) {
    final p = _players[_revealIdx];
    final role = p.id == _murdererId
        ? 'MURDERER'
        : (p.id == _detectiveId ? 'DETECTIVE' : 'CITIZEN');
    final desc = p.id == _murdererId
        ? 'Secretly wink at Citizens to eliminate them without the Detective catching you!'
        : (p.id == _detectiveId
            ? 'Watch everyone’s eyes! You have 2 accusations to catch the Murderer.'
            : 'Make eye contact! If the Murderer winks at you, wait 2 seconds and announce you’re out.');

    return PassDeviceCurtain(
      player: p,
      instruction: 'Tap to view your secret Murder role',
      accent: widget.game.accent,
      nextButtonLabel:
          _revealIdx + 1 < _players.length ? 'Hide & Pass' : 'Start Circle',
      revealedContent: Column(
        children: [
          Text(
            role,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: p.id == _murdererId
                  ? LokalTheme.red
                  : (p.id == _detectiveId ? LokalTheme.blue : LokalTheme.green),
            ),
          ),
          const SizedBox(height: 10),
          Text(desc, textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, color: secondary)),
        ],
      ),
      onDone: () {
        if (_revealIdx + 1 < _players.length) {
          setState(() => _revealIdx++);
        } else {
          setState(() => _phase = 'active');
        }
      },
    );
  }

  Widget _buildActive(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    int accLeft,
    Map<String, dynamic>? pub,
  ) {
    final myRole = isLan
        ? (widget.lanSession!.privateState['role']?.toString() ?? 'Citizen')
        : 'Circle Active';
    final me = _players.firstWhere((p) => p.id == widget.prefs.deviceId,
        orElse: () => _players.first);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: widget.game.accent.withValues(alpha: 0.4)),
          ),
          child: Column(
            children: [
              Text(
                isLan ? 'Role: $myRole' : 'Wink Murder in Progress',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: myRole == 'Murderer' ? LokalTheme.red : primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Detective Accusations Left: $accLeft',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: LokalTheme.orange),
              ),
            ],
          ),
        ),
        if (isLan && myRole == 'Citizen' && me.isAlive) ...[
          const SizedBox(height: 14),
          GlassButton.custom(
            onTap: () {
              HapticFeedback.heavyImpact();
              if (isHost) {
                _onClientAction(widget.prefs.deviceId, 'eliminated', {});
              } else {
                widget.lanSession!.sendAction('eliminated', {});
              }
            },
            width: double.infinity,
            height: 48,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.filled,
            tintColor: LokalTheme.red,
            child: const Text('I Got Winked At! (Mark Out)',
                style: TextStyle(fontWeight: FontWeight.w600, color: LokalTheme.red)),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          isLan && myRole == 'Detective'
              ? 'DETECTIVE: TAP A PLAYER TO ACCUSE'
              : (!isLan ? 'TAP TO MARK ELIMINATED OR ACCUSE' : 'PLAYERS IN CIRCLE'),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: secondary,
          ),
        ),
        const SizedBox(height: 8),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(
                  p.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.isAlive ? primary : secondary,
                    decoration: p.isAlive ? null : TextDecoration.lineThrough,
                  ),
                ),
                subtitle: Text(
                  p.isAlive ? 'Alive' : 'Eliminated',
                  style: TextStyle(
                    fontSize: 12,
                    color: p.isAlive ? LokalTheme.green : LokalTheme.red,
                  ),
                ),
                trailing: (!isLan || myRole == 'Detective') && p.isAlive
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isLan && p.id != _detectiveId)
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              onPressed: () {
                                setState(() {
                                  p.isAlive = false;
                                });
                                _checkMurdererWin();
                              },
                              child: const Text('Out',
                                  style: TextStyle(fontSize: 13, color: LokalTheme.orange)),
                            ),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            onPressed: () {
                              if (isLan && !isHost) {
                                widget.lanSession!.sendAction('accuse', {'targetId': p.id});
                              } else {
                                _handleAccusation(p.id);
                              }
                            },
                            child: const Text('Accuse',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: LokalTheme.red)),
                          ),
                        ],
                      )
                    : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult(Map<String, dynamic>? pub) {
    final murId = pub != null ? pub['murdererId']?.toString() ?? '' : _murdererId;
    final mur = _players.firstWhere((p) => p.id == murId, orElse: () => _players.first);
    final win = pub != null ? pub['winner']?.toString() ?? 'Round Over' : _winner;

    return GameEndView(
      title: win,
      subtitle: 'The Murderer was ${mur.name}.',
      accent: widget.game.accent,
      players: _players,
      canReplay: isHost,
      onReplay: () {
        if (isLan) {
          widget.lanSession!.triggerReplay();
        } else {
          _deal();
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
