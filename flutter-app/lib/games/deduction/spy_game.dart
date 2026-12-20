import 'dart:async';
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

bool isCorrectSpyLocationGuess(String guess, String location) =>
    guess.trim().toLowerCase() == location.trim().toLowerCase();

class SpyGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const SpyGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<SpyGameScreen> createState() => _SpyGameScreenState();
}

class _SpyGameScreenState extends State<SpyGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  late SpyLocation _location;
  late String _spyId;
  Map<String, String> _roles = {};
  String _phase = 'reveal'; // reveal, discuss, result
  int _revealIdx = 0;
  int _secondsLeft = 300;
  Timer? _timer;
  String _winner = '';
  bool _timeExpired = false;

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
        _newRound();
      }
    } else {
      _newRound();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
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
    if (isHost) _newRound();
  }

  void _newRound() {
    _timer?.cancel();
    final customRaw = (widget.prefs.customWordLists['spy'] ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final customLocs = customRaw
        .map((name) => SpyLocation(name, const [
              'Guest',
              'Host',
              'Guard',
              'Observer',
              'Specialist',
              'Manager',
            ]))
        .toList();
    final pool = customLocs.isEmpty
        ? DeductionData.spyLocations
        : (widget.prefs.customWordsReplaceBuiltIn
            ? customLocs
            : [...customLocs, ...DeductionData.spyLocations]);
    _location = pool[_rng.nextInt(pool.length)];
    _spyId = _players[_rng.nextInt(_players.length)].id;
    final rolesCopy = List<String>.from(_location.roles)..shuffle(_rng);
    _roles = {};
    for (var i = 0; i < _players.length; i++) {
      _roles[_players[i].id] = rolesCopy[i % rolesCopy.length];
    }
    _revealIdx = 0;
    _secondsLeft = 300;
    _winner = '';
    _timeExpired = false;
    _phase = isLan ? 'discuss' : 'reveal';
    if (isLan) {
      _startClock();
      _syncLan();
    } else {
      setState(() {});
    }
  }

  void _startClock() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
        if (isLan && isHost && _secondsLeft % 5 == 0) _syncLan();
      } else {
        _timer?.cancel();
        setState(() {
          _secondsLeft = 0;
          _timeExpired = true;
        });
        if (isLan && isHost) _syncLan();
      }
    });
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      final isSpy = p.id == _spyId;
      priv[p.id] = {
        'isSpy': isSpy,
        'location': isSpy ? '???' : _location.name,
        'role': isSpy ? 'Spy' : (_roles[p.id] ?? 'Visitor'),
      };
    }
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'secondsLeft': _secondsLeft,
        'timeExpired': _timeExpired,
        'winner': _winner,
        'location': _phase == 'result' ? _location.name : '',
        'spyId': _phase == 'result' ? _spyId : '',
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _finish(bool spyCaught) {
    _timer?.cancel();
    if (spyCaught) {
      _winner = 'Spy Caught!';
      for (final p in _players) {
        if (p.id != _spyId) p.score += 1;
      }
    } else {
      _winner = 'Spy Wins!';
      _players.firstWhere((p) => p.id == _spyId).score += 2;
    }
    _phase = 'result';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _showLocationsSheet() {
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        final primary = LokalTheme.primaryText(ctx);
        return InheritedGlassSurfaceStyle(
          surfaceStyle: GlassSurfaceStyle.solid,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Possible Locations',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: primary)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final loc in DeductionData.spyLocations)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: LokalTheme.chip(ctx),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(loc.name,
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: primary)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSpyGuessSheet() {
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        final primary = LokalTheme.primaryText(ctx);
        final secondary = LokalTheme.secondaryText(ctx);
        return InheritedGlassSurfaceStyle(
          surfaceStyle: GlassSurfaceStyle.solid,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              children: [
                Text(
                  'Where does the Spy think they are?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 12),
                GlassGroupedSection(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  margin: EdgeInsets.zero,
                  children: [
                    for (final location in DeductionData.spyLocations)
                      GlassListTile(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _finish(!isCorrectSpyLocationGuess(
                            location.name,
                            _location.name,
                          ));
                        },
                        title: Text(
                          location.name,
                          style: TextStyle(color: primary),
                        ),
                        trailing: Icon(
                          CupertinoIcons.chevron_right,
                          size: 15,
                          color: secondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase =
        pub != null ? (pub['phase']?.toString() ?? 'discuss') : _phase;
    final secs = pub != null
        ? ((pub['secondsLeft'] as num?)?.toInt() ?? 300)
        : _secondsLeft;
    final timeExpired = pub != null ? pub['timeExpired'] == true : _timeExpired;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Spy',
              subtitle: 'Location Deduction',
              accent: widget.game.accent,
              onClose: () async {
                if (isLan) await widget.lanSession!.leaveOrClose();
                if (context.mounted) Navigator.of(context).pop();
              },
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.map_fill, size: 18, color: primary),
                  onPressed: _showLocationsSheet,
                ),
                const SizedBox(width: 8),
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
                'discuss' => _buildDiscuss(
                    primary, secondary, card, border, secs, timeExpired),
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
    final isSpy = p.id == _spyId;
    return PassDeviceCurtain(
      player: p,
      instruction: 'Tap to see the secret location & your role',
      accent: widget.game.accent,
      nextButtonLabel:
          _revealIdx + 1 < _players.length ? 'Hide & Pass' : 'Start Clock',
      revealedContent: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isSpy ? 'YOU ARE THE SPY' : _location.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: isSpy ? LokalTheme.red : widget.game.accent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSpy
                ? 'Blend in and deduce the location!'
                : 'Your Role: ${_roles[p.id]}',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: primary),
          ),
        ],
      ),
      onDone: () {
        if (_revealIdx + 1 < _players.length) {
          setState(() => _revealIdx++);
        } else {
          setState(() => _phase = 'discuss');
          _startClock();
        }
      },
    );
  }

  Widget _buildDiscuss(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    int secs,
    bool timeExpired,
  ) {
    final mins = (secs ~/ 60).toString();
    final rem = (secs % 60).toString().padLeft(2, '0');
    final priv = isLan ? widget.lanSession!.privateState : null;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          if (isLan && priv != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: widget.game.accent.withValues(alpha: 0.4)),
              ),
              child: Column(
                children: [
                  Text(
                    priv['isSpy'] == true
                        ? 'YOU ARE THE SPY'
                        : '${priv['location']}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: priv['isSpy'] == true
                          ? LokalTheme.red
                          : widget.game.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    priv['isSpy'] == true
                        ? 'Tap the Map icon above to view locations'
                        : 'Role: ${priv['role']}',
                    style: TextStyle(fontSize: 13.5, color: secondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$mins:$rem',
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    timeExpired
                        ? 'Time is up. Make a final accusation, then resolve the vote.'
                        : 'Ask sharp questions about the location.\nTap the Map icon to view all 18 locations.',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 14, height: 1.4, color: secondary),
                  ),
                ],
              ),
            ),
          ),
          if (isHost) ...[
            const SizedBox(height: 16),
            GlassButton.custom(
              onTap: _showSpyGuessSheet,
              width: double.infinity,
              height: 50,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text(
                'Spy Guesses Location',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GlassButton.custom(
                    onTap: () => _finish(false),
                    height: 50,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.filled,
                    tintColor: LokalTheme.red,
                    child: const Text('Spy Wins (not caught)',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: LokalTheme.red)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassButton.custom(
                    onTap: () => _finish(true),
                    height: 50,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: widget.game.accent,
                    child: const Text('Spy Caught (vote)',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResult(Map<String, dynamic>? pub) {
    final loc =
        pub != null ? pub['location']?.toString() ?? '' : _location.name;
    final spyId = pub != null ? pub['spyId']?.toString() ?? '' : _spyId;
    final spy =
        _players.firstWhere((p) => p.id == spyId, orElse: () => _players.first);
    final win =
        pub != null ? pub['winner']?.toString() ?? 'Round Over' : _winner;

    return GameEndView(
      title: win,
      subtitle: 'Spy: ${spy.name} · Location: $loc',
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
