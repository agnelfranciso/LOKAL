import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class WhoAmIGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const WhoAmIGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<WhoAmIGameScreen> createState() => _WhoAmIGameScreenState();
}

class _WhoAmIGameScreenState extends State<WhoAmIGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  Map<String, String> _identities = {};
  final Set<String> _guessedIds = {};
  int _passIdx = 0;
  bool _end = false;
  int _prepSeconds = 0; // >0 while counting down 3..2..1 before reveal
  bool _passRevealed = false;
  Timer? _prepTimer;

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
        _dealIdentities();
      }
    } else {
      _dealIdentities();
    }
  }

  @override
  void dispose() {
    _prepTimer?.cancel();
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
    if (isHost) _dealIdentities();
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'guessed' && !_guessedIds.contains(pid)) {
      _guessedIds.add(pid);
      _players.firstWhere((p) => p.id == pid).score += 1;
      if (_guessedIds.length >= _players.length) _end = true;
      _syncLan();
    }
  }

  void _dealIdentities() {
    final pool = List<String>.from(
        widget.prefs.resolveWords('who_am_i', ClassicsData.whoAmI))
      ..shuffle(_rng);
    _identities = {};
    for (var i = 0; i < _players.length; i++) {
      _identities[_players[i].id] = pool[i % pool.length];
    }
    _guessedIds.clear();
    _passIdx = 0;
    _prepSeconds = 0;
    _passRevealed = false;
    _prepTimer?.cancel();
    _end = false;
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
      final visibleOthers = <String, String>{};
      for (final other in _players) {
        if (other.id != p.id || _guessedIds.contains(p.id)) {
          visibleOthers[other.id] = _identities[other.id] ?? '';
        }
      }
      priv[p.id] = {'visibleIdentities': visibleOthers};
    }
    widget.lanSession!.pushState(
      {
        'guessedIds': _guessedIds.toList(),
        'end': _end,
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
    final isEnd = pub != null ? (pub['end'] == true) : _end;
    final guessed = pub != null
        ? ((pub['guessedIds'] as List?)?.map((e) => e.toString()).toSet() ?? {})
        : _guessedIds;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Who Am I?',
              subtitle: isLan ? 'Everyone sees others, not themselves' : 'Forehead Identity',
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
              child: isEnd
                  ? GameEndView(
                      title: 'Identities Solved!',
                      subtitle: 'Everyone figured out who they were.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: isHost,
                      onReplay: () {
                        if (isLan) {
                          widget.lanSession!.triggerReplay();
                        } else {
                          _dealIdentities();
                        }
                      },
                      onExit: () async {
                        if (isLan) await widget.lanSession!.leaveOrClose();
                        if (mounted) Navigator.of(context).pop();
                      },
                    )
                  : (isLan
                      ? _buildLanView(primary, secondary, card, guessed)
                      : _buildPassView(primary, secondary, card)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanView(Color primary, Color secondary, Color card, Set<String> guessed) {
    final visible = (widget.lanSession!.privateState['visibleIdentities'] as Map?)
            ?.cast<String, dynamic>() ??
        {};
    final iGuessed = guessed.contains(widget.prefs.deviceId);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Ask Yes/No questions on your turn to deduce your own identity!',
          style: TextStyle(fontSize: 14.5, color: secondary),
        ),
        const SizedBox(height: 14),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(p.name, style: TextStyle(fontWeight: FontWeight.w600, color: primary)),
                subtitle: Text(
                  p.id == widget.prefs.deviceId && !iGuessed
                      ? '??? (Hidden from you!)'
                      : (visible[p.id]?.toString() ?? '???'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.id == widget.prefs.deviceId && !iGuessed
                        ? LokalTheme.red
                        : widget.game.accent,
                  ),
                ),
                trailing: guessed.contains(p.id)
                    ? const Icon(CupertinoIcons.checkmark_circle_fill, color: LokalTheme.green)
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (!iGuessed)
          GlassButton.custom(
            onTap: () {
              if (isHost) {
                _onClientAction(widget.prefs.deviceId, 'guessed', {});
                setState(() {});
              } else {
                widget.lanSession!.sendAction('guessed', {});
              }
            },
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: LokalTheme.green,
            child: const Text('I Guessed My Identity!',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: CupertinoColors.white)),
          ),
      ],
    );
  }

  void _startPassPrep() {
    _prepTimer?.cancel();
    setState(() {
      _prepSeconds = 3;
      _passRevealed = false;
    });
    _prepTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_prepSeconds > 1) {
        if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
        setState(() => _prepSeconds--);
      } else {
        _prepTimer?.cancel();
        if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
        setState(() {
          _prepSeconds = 0;
          _passRevealed = true;
        });
      }
    });
  }

  Widget _buildPassView(Color primary, Color secondary, Color card) {
    final current = _players[_passIdx];
    final id = _identities[current.id] ?? 'Mystery';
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
              PlayerAvatar(player: current, size: 54),
              const SizedBox(height: 10),
              Text(
                _passRevealed
                    ? 'Ask Yes/No questions to guess!'
                    : 'Hold phone to ${current.name}’s forehead!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: secondary),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                      color: widget.game.accent.withValues(alpha: 0.45)),
                ),
                child: _passRevealed
                    ? Text(
                        id,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: primary),
                      )
                    : _prepSeconds > 0
                        ? Column(
                            children: [
                              Text(
                                '$_prepSeconds',
                                style: TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.w800,
                                  color: widget.game.accent,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Raise phone to forehead — don’t peek!',
                                textAlign: TextAlign.center,
                                style:
                                    TextStyle(fontSize: 13.5, color: secondary),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Icon(CupertinoIcons.person_crop_circle_badge_checkmark,
                                  size: 40, color: widget.game.accent),
                              const SizedBox(height: 10),
                              Text(
                                'Ready, ${current.name}?',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap below to start a 3-second countdown so you can place the phone on your forehead.',
                                textAlign: TextAlign.center,
                                style:
                                    TextStyle(fontSize: 13.5, color: secondary),
                              ),
                            ],
                          ),
              ),
              const SizedBox(height: 24),
              if (!_passRevealed && _prepSeconds == 0)
                GlassButton.custom(
                  onTap: _startPassPrep,
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: const Text(
                    'Start 3s Prep Countdown',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white),
                  ),
                )
              else if (_passRevealed)
                GlassButton.custom(
                  onTap: () {
                    current.score += 1;
                    _passRevealed = false;
                    _prepSeconds = 0;
                    if (_passIdx + 1 < _players.length) {
                      setState(() => _passIdx++);
                    } else {
                      setState(() => _end = true);
                    }
                  },
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: Text(
                    _passIdx + 1 < _players.length
                        ? 'Guessed! Next Player'
                        : 'Finish Round',
                    style: const TextStyle(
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
}
