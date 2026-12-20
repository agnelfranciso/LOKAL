import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

enum _WolfRole { wolf, seer, doctor, villager }

class WerewolfGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const WerewolfGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<WerewolfGameScreen> createState() => _WerewolfGameScreenState();
}

class _WerewolfGameScreenState extends State<WerewolfGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  bool _mafiaTheme = false;

  String _phase = 'setup'; // setup, role_reveal, night, dawn, day_vote, result
  Map<String, _WolfRole> _roles = {};
  int _revealIdx = 0;

  // Night actions
  int _nightStep = 0; // 0: Wolves, 1: Seer, 2: Doctor
  String? _wolfTargetId;
  String? _doctorSaveId;
  String? _seerInspectedId;
  String _dawnReport = '';
  String? _winner;

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith(isAlive: true)).toList();
    if (isLan) {
      widget.lanSession!.addListener(_onLanUpdate);
      widget.lanSession!.onGameReplayed = _onReplay;
      widget.lanSession!.onRoomEnded = (_) {
        if (mounted) Navigator.of(context).pop();
      };
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _onClientAction;
        _dealRoles();
      }
    }
  }

  @override
  void dispose() {
    if (isLan) {
      widget.lanSession!.removeListener(_onLanUpdate);
      if (widget.lanSession!.onGameReplayed == _onReplay) {
        widget.lanSession!.onGameReplayed = null;
      }
    }
    super.dispose();
  }

  void _onLanUpdate() {
    if (mounted && !isHost) {
      setState(() => _players = widget.lanSession!.players);
    }
  }

  void _onReplay() {
    if (isHost) _dealRoles();
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    final role = _roles[pid];
    if (_phase == 'night' && action == 'night_pick') {
      final target = payload['targetId']?.toString();
      if (role == _WolfRole.wolf) _wolfTargetId = target;
      if (role == _WolfRole.doctor) _doctorSaveId = target;
      if (role == _WolfRole.seer) _seerInspectedId = target;
      _syncLan();
    }
  }

  void _dealRoles() {
    for (final p in _players) {
      p.isAlive = true;
    }
    final shuffled = List<Player>.from(_players)..shuffle(_rng);
    final wolfCount = _players.length >= 8 ? 2 : 1;
    _roles = {};
    for (var i = 0; i < shuffled.length; i++) {
      if (i < wolfCount) {
        _roles[shuffled[i].id] = _WolfRole.wolf;
      } else if (i == wolfCount) {
        _roles[shuffled[i].id] = _WolfRole.seer;
      } else if (i == wolfCount + 1 && shuffled.length >= 5) {
        _roles[shuffled[i].id] = _WolfRole.doctor;
      } else {
        _roles[shuffled[i].id] = _WolfRole.villager;
      }
    }
    _revealIdx = 0;
    _wolfTargetId = null;
    _doctorSaveId = null;
    _seerInspectedId = null;
    _winner = null;
    _phase = isLan ? 'night' : 'role_reveal';
    _nightStep = 0;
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
      final r = _roles[p.id] ?? _WolfRole.villager;
      priv[p.id] = {
        'role': r.name,
        'seerResult': r == _WolfRole.seer && _seerInspectedId != null
            ? (_roles[_seerInspectedId!] == _WolfRole.wolf
                ? 'WOLF'
                : 'INNOCENT')
            : '',
      };
    }
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'mafiaTheme': _mafiaTheme,
        'dawnReport': _dawnReport,
        'winner': _winner,
        'wolfPicked': _wolfTargetId != null,
        'doctorPicked': _doctorSaveId != null,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  String _roleTitle(_WolfRole r) {
    return switch (r) {
      _WolfRole.wolf => _mafiaTheme ? 'Mafia' : 'Werewolf',
      _WolfRole.seer => _mafiaTheme ? 'Detective' : 'Seer',
      _WolfRole.doctor => 'Doctor',
      _WolfRole.villager => _mafiaTheme ? 'Citizen' : 'Villager',
    };
  }

  String _roleDesc(_WolfRole r) {
    return switch (r) {
      _WolfRole.wolf => 'Eliminate a player each night and survive day votes.',
      _WolfRole.seer =>
        'Inspect one player each night to learn their alignment.',
      _WolfRole.doctor => 'Protect one player each night from elimination.',
      _WolfRole.villager =>
        'Discuss, spot bluffs, and vote out the hidden threat.',
    };
  }

  void _resolveNight() {
    if (_wolfTargetId != null && _wolfTargetId != _doctorSaveId) {
      final victim = _players.firstWhere((p) => p.id == _wolfTargetId);
      victim.isAlive = false;
      _dawnReport = '${victim.name} was eliminated during the night!';
    } else if (_wolfTargetId != null && _wolfTargetId == _doctorSaveId) {
      _dawnReport = 'The Doctor saved the night’s target! Nobody fell.';
    } else {
      _dawnReport = 'A quiet night — nobody was eliminated.';
    }
    _wolfTargetId = null;
    _doctorSaveId = null;
    _seerInspectedId = null;
    if (_checkWin()) return;
    _phase = 'dawn';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _eliminateDay(Player target) {
    target.isAlive = false;
    if (_checkWin()) return;
    _phase = 'night';
    _nightStep = 0;
    if (isLan) _syncLan();
    setState(() {});
  }

  bool _checkWin() {
    final alive = _players.where((p) => p.isAlive).toList();
    final wolves = alive.where((p) => _roles[p.id] == _WolfRole.wolf).length;
    final good = alive.length - wolves;
    if (wolves == 0) {
      _winner = _mafiaTheme ? 'Citizens Win!' : 'Village Wins!';
      for (final p in _players) {
        if (_roles[p.id] != _WolfRole.wolf) p.score += 1;
      }
      _phase = 'result';
      if (isLan) _syncLan();
      setState(() {});
      return true;
    }
    if (wolves >= good) {
      _winner = _mafiaTheme ? 'Mafia Wins!' : 'Werewolves Win!';
      for (final p in _players) {
        if (_roles[p.id] == _WolfRole.wolf) p.score += 2;
      }
      _phase = 'result';
      if (isLan) _syncLan();
      setState(() {});
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'night') : _phase;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: _mafiaTheme ? 'Mafia' : 'Werewolf',
              subtitle: 'Digital Game Master',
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
                'setup' => _buildSetup(primary, secondary),
                'role_reveal' => _buildRoleReveal(primary, secondary),
                'night' => _buildNight(primary, secondary, card, border, pub),
                'dawn' => _buildDawn(primary, secondary, card, border, pub),
                'day_vote' => _buildDayVote(primary, secondary),
                _ => _buildResult(pub),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetup(Color primary, Color secondary) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'THEME',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: secondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassSegmentedControl(
                    segments: const [
                      GlassSegment(label: 'Werewolf'),
                      GlassSegment(label: 'Mafia'),
                    ],
                    selectedIndex: _mafiaTheme ? 1 : 0,
                    onSegmentSelected: (idx) =>
                        setState(() => _mafiaTheme = idx == 1),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GlassButton.custom(
                onTap: _dealRoles,
                width: double.infinity,
                height: 52,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.prominent,
                tintColor: widget.game.accent,
                child: const Text(
                  'Deal Secret Roles',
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

  Widget _buildRoleReveal(Color primary, Color secondary) {
    final p = _players[_revealIdx];
    final role = _roles[p.id] ?? _WolfRole.villager;
    return PassDeviceCurtain(
      player: p,
      instruction: 'Tap to see your secret role',
      accent: widget.game.accent,
      nextButtonLabel:
          _revealIdx + 1 < _players.length ? 'Hide & Pass' : 'Begin Night 1',
      revealedContent: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _roleTitle(role).toUpperCase(),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color:
                  role == _WolfRole.wolf ? LokalTheme.red : widget.game.accent,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _roleDesc(role),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: secondary),
          ),
        ],
      ),
      onDone: () {
        if (_revealIdx + 1 < _players.length) {
          setState(() => _revealIdx++);
        } else {
          setState(() {
            _phase = 'night';
            _nightStep = 0;
          });
        }
      },
    );
  }

  Widget _buildNight(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final alive = _players.where((p) => p.isAlive).toList();
    if (isLan) {
      final priv = widget.lanSession!.privateState;
      final roleName = priv['role']?.toString() ?? 'villager';
      final seerRes = priv['seerResult']?.toString() ?? '';
      final role = _WolfRole.values.firstWhere(
        (e) => e.name == roleName,
        orElse: () => _WolfRole.villager,
      );
      final meAlive = _players
          .firstWhere((p) => p.id == widget.prefs.deviceId,
              orElse: () => _players.first)
          .isAlive;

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
                Text('NIGHT PHASE',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: widget.game.accent)),
                const SizedBox(height: 6),
                Text(
                  'You are: ${_roleTitle(role)}${meAlive ? "" : " (Eliminated)"}',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: primary),
                ),
                const SizedBox(height: 4),
                Text(_roleDesc(role),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: secondary)),
                if (seerRes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Inspection Result: $seerRes',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: LokalTheme.orange)),
                ],
              ],
            ),
          ),
          if (meAlive && role != _WolfRole.villager) ...[
            const SizedBox(height: 18),
            Text(
              role == _WolfRole.wolf
                  ? 'Select a victim:'
                  : (role == _WolfRole.seer
                      ? 'Inspect a player:'
                      : 'Protect a player:'),
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: primary),
            ),
            const SizedBox(height: 10),
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              margin: EdgeInsets.zero,
              children: [
                for (final p in alive)
                  GlassListTile(
                    onTap: () {
                      if (isHost) {
                        _onClientAction(widget.prefs.deviceId, 'night_pick',
                            {'targetId': p.id});
                        setState(() {});
                      } else {
                        widget.lanSession!
                            .sendAction('night_pick', {'targetId': p.id});
                      }
                    },
                    leading: PlayerAvatar(player: p, size: 34),
                    title: Text(p.name, style: TextStyle(color: primary)),
                    trailing: Icon(CupertinoIcons.chevron_right,
                        size: 15, color: secondary),
                  ),
              ],
            ),
          ],
          if (isHost) ...[
            const SizedBox(height: 20),
            GlassButton.custom(
              onTap: _resolveNight,
              width: double.infinity,
              height: 50,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text(
                'Wake Village (Resolve Night)',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.white),
              ),
            ),
          ],
        ],
      );
    }

    // Pass & Play Moderator flow
    final stepTitles = [
      'Everyone close eyes.\n${_mafiaTheme ? "Mafia" : "Werewolves"}, wake up and pick a victim:',
      '${_mafiaTheme ? "Detective" : "Seer"}, wake up and inspect someone:',
      'Doctor, wake up and choose someone to protect:',
    ];
    final hasDoctor = _roles.values.contains(_WolfRole.doctor);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Icon(CupertinoIcons.moon_stars_fill,
                  size: 36, color: widget.game.accent),
              const SizedBox(height: 12),
              Text(
                stepTitles[_nightStep],
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: primary),
              ),
              if (_nightStep == 1 && _seerInspectedId != null) ...[
                const SizedBox(height: 10),
                Text(
                  '${_players.firstWhere((p) => p.id == _seerInspectedId).name} is ${_roles[_seerInspectedId!] == _WolfRole.wolf ? "EVIL!" : "INNOCENT"}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _roles[_seerInspectedId!] == _WolfRole.wolf
                        ? LokalTheme.red
                        : LokalTheme.green,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in alive)
              GlassListTile(
                onTap: () {
                  setState(() {
                    if (_nightStep == 0) {
                      _wolfTargetId = p.id;
                      _nightStep = 1;
                    } else if (_nightStep == 1) {
                      _seerInspectedId = p.id;
                    } else {
                      _doctorSaveId = p.id;
                      _resolveNight();
                    }
                  });
                },
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(p.name, style: TextStyle(color: primary)),
                trailing: Icon(CupertinoIcons.chevron_right,
                    size: 15, color: secondary),
              ),
          ],
        ),
        if (_nightStep == 1) ...[
          const SizedBox(height: 16),
          GlassButton.custom(
            onTap: () {
              if (hasDoctor) {
                setState(() => _nightStep = 2);
              } else {
                _resolveNight();
              }
            },
            width: double.infinity,
            height: 48,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              hasDoctor ? 'Next: Doctor' : 'Wake Village',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDawn(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final report =
        pub != null ? pub['dawnReport']?.toString() ?? '' : _dawnReport;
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
                    const Icon(CupertinoIcons.sun_max_fill,
                        size: 46, color: LokalTheme.orange),
                    const SizedBox(height: 14),
                    Text('Dawn Breaks',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: primary)),
                    const SizedBox(height: 8),
                    Text(report,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 16, height: 1.4, color: secondary)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (isHost)
                GlassButton.custom(
                  onTap: () {
                    _phase = 'day_vote';
                    if (isLan) _syncLan();
                    setState(() {});
                  },
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: const Text(
                    'Debate & Vote Someone Out',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDayVote(Color primary, Color secondary) {
    final alive = _players.where((p) => p.isAlive).toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          isHost
              ? 'Tap the player eliminated by group vote:'
              : 'Group is debating & voting…',
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.w600, color: primary),
        ),
        const SizedBox(height: 14),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in alive)
              GlassListTile(
                onTap: isHost ? () => _eliminateDay(p) : null,
                leading: PlayerAvatar(player: p, size: 38),
                title: Text(p.name, style: TextStyle(color: primary)),
                trailing: isHost
                    ? const Icon(CupertinoIcons.xmark_circle,
                        color: LokalTheme.red)
                    : null,
              ),
          ],
        ),
        if (isHost) ...[
          const SizedBox(height: 16),
          GlassButton.custom(
            onTap: () {
              _phase = 'night';
              _nightStep = 0;
              if (isLan) _syncLan();
              setState(() {});
            },
            width: double.infinity,
            height: 48,
            shape: LokalTheme.btnShape,
            child: Text('Skip Vote (Go to Night)',
                style: TextStyle(color: primary)),
          ),
        ],
      ],
    );
  }

  Widget _buildResult(Map<String, dynamic>? pub) {
    final title = pub != null
        ? pub['winner']?.toString() ?? 'Game Over'
        : (_winner ?? 'Game Over');
    return GameEndView(
      title: title,
      subtitle: 'All roles revealed — play again or close room.',
      accent: widget.game.accent,
      players: _players,
      canReplay: isHost,
      onReplay: () {
        if (isLan) {
          widget.lanSession!.triggerReplay();
        } else {
          _dealRoles();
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
