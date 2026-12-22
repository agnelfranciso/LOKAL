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

bool murderPairCaughtMurderer({
  required String firstTargetId,
  required String secondTargetId,
  required String murdererId,
}) =>
    firstTargetId == secondTargetId && firstTargetId == murdererId;

class _MurderGameScreenState extends State<MurderGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  late String _murdererId;
  String _phase = 'reveal'; // reveal, active, result
  int _revealIdx = 0;
  String? _pendingAccuserId;
  String? _pendingTargetId;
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
    if (mounted && !isHost)
      setState(() => _players = widget.lanSession!.players);
  }

  void _onReplay() {
    if (isHost) _deal();
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'eliminated') {
      _markEliminated(pid);
    } else if (action == 'accuse' && pid != _murdererId) {
      final targetId = payload['targetId']?.toString() ?? '';
      _handleAccusation(pid, targetId);
    }
  }

  Future<void> _showAccusationPicker(String accuserId) async {
    final targets = _players
        .where((player) => player.isAlive && player.id != accuserId)
        .toList();
    if (targets.isEmpty) return;
    final targetId = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Who are you accusing?'),
        actions: [
          for (final player in targets)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, player.id),
              child: Text(player.name),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (targetId != null) _handleAccusation(accuserId, targetId);
  }

  void _deal() {
    for (final p in _players) {
      p.isAlive = true;
    }
    _murdererId = _players[_rng.nextInt(_players.length)].id;
    _pendingAccuserId = null;
    _pendingTargetId = null;
    _revealIdx = 0;
    _winner = '';
    _phase = isLan ? 'active' : 'reveal';
    if (isLan) {
      _syncLan();
      if (mounted) setState(() {});
    } else {
      setState(() {});
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      priv[p.id] = {'role': p.id == _murdererId ? 'Murderer' : 'Citizen'};
    }
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'winner': _winner,
        'pendingAccuserId': _pendingAccuserId ?? '',
        'pendingTargetId': _pendingTargetId ?? '',
        'murdererId': _phase == 'result' ? _murdererId : '',
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _checkMurdererWin() {
    final livingCivilians =
        _players.where((p) => p.isAlive && p.id != _murdererId).length;
    if (livingCivilians <= (_players.length >= 3 ? 1 : 0)) {
      _winner = 'Murderer Wins!';
      _players.firstWhere((p) => p.id == _murdererId).score += 2;
      _phase = 'result';
    }
  }

  void _markEliminated(String playerId) {
    final playerIndex = _players.indexWhere((p) => p.id == playerId);
    if (_phase != 'active' ||
        playerIndex < 0 ||
        !_players[playerIndex].isAlive ||
        playerId == _murdererId) {
      return;
    }
    _players[playerIndex].isAlive = false;
    if (_pendingAccuserId == playerId) {
      _pendingAccuserId = null;
      _pendingTargetId = null;
    }
    _checkMurdererWin();
    _syncLan();
    if (mounted) setState(() {});
  }

  void _handleAccusation(String accuserId, String targetId) {
    final accuserIndex = _players.indexWhere((p) => p.id == accuserId);
    final targetIndex = _players.indexWhere((p) => p.id == targetId);
    if (_phase != 'active' ||
        accuserIndex < 0 ||
        targetIndex < 0 ||
        !_players[accuserIndex].isAlive ||
        accuserId == _murdererId ||
        !_players[targetIndex].isAlive ||
        targetId == accuserId ||
        _pendingAccuserId == accuserId) {
      return;
    }

    if (_pendingAccuserId == null) {
      _pendingAccuserId = accuserId;
      _pendingTargetId = targetId;
    } else {
      final firstAccuserId = _pendingAccuserId!;
      final firstTargetId = _pendingTargetId!;
      _pendingAccuserId = null;
      _pendingTargetId = null;
      if (murderPairCaughtMurderer(
        firstTargetId: firstTargetId,
        secondTargetId: targetId,
        murdererId: _murdererId,
      )) {
        _players.firstWhere((p) => p.id == _murdererId).isAlive = false;
        _winner = 'Civilians Caught the Murderer!';
        for (final p in _players) {
          if (p.isAlive && p.id != _murdererId) p.score += 1;
        }
        _phase = 'result';
      } else {
        for (final id in [firstAccuserId, accuserId]) {
          _players.firstWhere((p) => p.id == id).isAlive = false;
        }
        _checkMurdererWin();
      }
    }
    _syncLan();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'active') : _phase;
    final pendingAccuserId =
        pub != null ? pub['pendingAccuserId']?.toString() : _pendingAccuserId;
    final pendingTargetId =
        pub != null ? pub['pendingTargetId']?.toString() : _pendingTargetId;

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
                  icon: Icon(CupertinoIcons.question_circle,
                      size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: switch (phase) {
                'reveal' => _buildReveal(primary, secondary),
                'active' => _buildActive(
                    primary,
                    secondary,
                    card,
                    border,
                    pub,
                    pendingAccuserId,
                    pendingTargetId,
                  ),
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
    final isMurderer = p.id == _murdererId;
    final role = isMurderer ? 'MURDERER' : 'CIVILIAN';
    final desc = isMurderer
        ? 'Secretly wink at a civilian. They should wait 2 seconds, then cross their arms.'
        : 'If the Murderer winks at you, wait 2 seconds and cross your arms. To accuse, raise your arm and wait for a second civilian to join.';

    return PassDeviceCurtain(
      player: p,
      instruction: 'Tap to view your secret Murder role',
      accent: widget.game.accent,
      nextButtonLabel:
          _revealIdx + 1 < _players.length ? 'Hide & Pass' : 'Start Circle',
      revealedContent: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            role,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: isMurderer ? LokalTheme.red : LokalTheme.green,
            ),
          ),
          const SizedBox(height: 10),
          Text(desc,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, color: secondary)),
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
    Map<String, dynamic>? pub,
    String? pendingAccuserId,
    String? pendingTargetId,
  ) {
    final myRole = isLan
        ? (widget.lanSession!.privateState['role']?.toString() ?? 'Citizen')
        : 'Circle Active';
    final me = _players.firstWhere((p) => p.id == widget.prefs.deviceId,
        orElse: () => _players.first);
    final pendingAccuser = pendingAccuserId == null || pendingAccuserId.isEmpty
        ? null
        : _players.firstWhere(
            (p) => p.id == pendingAccuserId,
            orElse: () => _players.first,
          );
    final pendingTarget = pendingTargetId == null || pendingTargetId.isEmpty
        ? null
        : _players.firstWhere(
            (p) => p.id == pendingTargetId,
            orElse: () => _players.first,
          );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.4)),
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
                pendingAccuser == null
                    ? 'Accuse in pairs: two civilians point to the same suspect.'
                    : 'Waiting for a second civilian to join ${pendingAccuser.name}’s accusation of ${pendingTarget?.name ?? 'a suspect'}.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: secondary),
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
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: LokalTheme.red)),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          isLan && myRole == 'Citizen'
              ? 'TAP A SUSPECT TO JOIN A PAIRED ACCUSATION'
              : (!isLan
                  ? 'SELECT A PLAYER TO ACT AS ACCUSER'
                  : 'PLAYERS IN CIRCLE'),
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
                trailing: !isLan && p.isAlive
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            onPressed: () => _markEliminated(p.id),
                            child: const Text('Out',
                                style: TextStyle(
                                    fontSize: 13, color: LokalTheme.orange)),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            onPressed: _pendingAccuserId == p.id
                                ? null
                                : () => _showAccusationPicker(p.id),
                            child: const Text('Accuse',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: LokalTheme.red)),
                          ),
                        ],
                      )
                    : (isLan &&
                            myRole == 'Citizen' &&
                            me.isAlive &&
                            p.isAlive &&
                            p.id != me.id &&
                            pendingAccuserId != widget.prefs.deviceId
                        ? CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            onPressed: () {
                              if (isHost) {
                                _handleAccusation(widget.prefs.deviceId, p.id);
                              } else {
                                widget.lanSession!
                                    .sendAction('accuse', {'targetId': p.id});
                              }
                            },
                            child: const Text('Accuse',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: LokalTheme.red)),
                          )
                        : null),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult(Map<String, dynamic>? pub) {
    final murId =
        pub != null ? pub['murdererId']?.toString() ?? '' : _murdererId;
    final mur =
        _players.firstWhere((p) => p.id == murId, orElse: () => _players.first);
    final win =
        pub != null ? pub['winner']?.toString() ?? 'Round Over' : _winner;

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
