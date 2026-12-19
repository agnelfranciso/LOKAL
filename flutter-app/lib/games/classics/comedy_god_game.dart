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

/// LAN-only multiplayer showcase game: Comedy God!
class ComedyGodGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const ComedyGodGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<ComedyGodGameScreen> createState() => _ComedyGodGameScreenState();
}

class _ComedyGodGameScreenState extends State<ComedyGodGameScreen> {
  final _rng = Random();
  final TextEditingController _ctrl = TextEditingController();
  late List<Player> _players;
  int _round = 1;
  int _maxRounds = 5;
  String _prompt = '';
  String _phase = 'write'; // write, vote, reveal, end
  Map<String, String> _punchlines = {};
  Map<String, String> _votes = {};

  bool get isHost => widget.lanSession.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _maxRounds = (widget.lanSession.gameSettings['rounds'] as num?)?.toInt() ?? 5;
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
    _ctrl.dispose();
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
      _newRound();
    }
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit' && _phase == 'write') {
      final line = payload['text']?.toString().trim() ?? '';
      if (line.isEmpty) return;
      _punchlines[pid] = line;
      if (_punchlines.length >= _players.length) {
        _phase = 'vote';
      }
      _sync();
    } else if (action == 'vote' && _phase == 'vote') {
      final target = payload['targetId']?.toString() ?? '';
      if (target.isEmpty || target == pid) return;
      _votes[pid] = target;
      if (_votes.length >= _players.length) {
        _tally();
      } else {
        _sync();
      }
    }
  }

  void _newRound() {
    _prompt = ClassicsData
        .comedyGodPrompts[_rng.nextInt(ClassicsData.comedyGodPrompts.length)];
    _punchlines = {};
    _votes = {};
    _ctrl.clear();
    _phase = 'write';
    _sync();
  }

  void _tally() {
    for (final targetId in _votes.values) {
      final p = _players.where((x) => x.id == targetId).firstOrNull;
      if (p != null) p.score += 1;
    }
    _phase = 'reveal';
    _sync();
  }

  void _next() {
    if (_round >= _maxRounds) {
      _phase = 'end';
      _sync();
    } else {
      _round++;
      _newRound();
    }
  }

  void _sync() {
    if (!isHost) return;
    widget.lanSession.pushState(
      {
        'phase': _phase,
        'round': _round,
        'maxRounds': _maxRounds,
        'prompt': _prompt,
        'submittedCount': _punchlines.length,
        'punchlines': _phase != 'write' ? _punchlines : <String, String>{},
        'votes': _votes,
      },
      updatedPlayers: _players,
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);

    final pub = isHost ? null : widget.lanSession.publicState;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'write') : _phase;
    final round = pub != null ? ((pub['round'] as num?)?.toInt() ?? 1) : _round;
    final maxR = pub != null ? ((pub['maxRounds'] as num?)?.toInt() ?? _maxRounds) : _maxRounds;
    final prompt = pub != null ? (pub['prompt']?.toString() ?? '') : _prompt;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Comedy God',
              subtitle: 'Round $round of $maxR · LAN Multiplayer',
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
                'write' => _buildWrite(primary, secondary, card, chip, prompt, pub),
                'vote' => _buildVote(primary, secondary, card, border, prompt, pub),
                'reveal' => _buildReveal(primary, secondary, card, border, pub),
                _ => GameEndView(
                    title: 'All Hail the Comedy God!',
                    subtitle: 'Funniest punchlines crowned.',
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

  Widget _buildWrite(
    Color primary,
    Color secondary,
    Color card,
    Color chip,
    String prompt,
    Map<String, dynamic>? pub,
  ) {
    final submitted = _punchlines.containsKey(widget.prefs.deviceId);
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _punchlines.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
            ),
            child: Text(
              prompt,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: primary),
            ),
          ),
          const SizedBox(height: 18),
          if (!submitted) ...[
            CupertinoTextField(
              controller: _ctrl,
              maxLines: 3,
              placeholder: 'Drop your funniest punchline…',
              style: TextStyle(color: primary, fontSize: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(16)),
            ),
            const SizedBox(height: 14),
            GlassButton.custom(
              onTap: () {
                final txt = _ctrl.text.trim();
                if (txt.isEmpty) return;
                if (isHost) {
                  _onClientAction(widget.prefs.deviceId, 'submit', {'text': txt});
                } else {
                  widget.lanSession.sendAction('submit', {'text': txt});
                  setState(() => _punchlines[widget.prefs.deviceId] = txt);
                }
              },
              width: double.infinity,
              height: 52,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text('Submit Punchline',
                  style: TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white)),
            ),
          ] else
            Text('Submitted! Waiting for others ($subCount/${_players.length})…',
                style: TextStyle(fontSize: 15, color: secondary)),
        ],
      ),
    );
  }

  Widget _buildVote(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    String prompt,
    Map<String, dynamic>? pub,
  ) {
    final map = pub != null
        ? ((pub['punchlines'] as Map?)?.cast<String, dynamic>() ?? {})
        : _punchlines;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;
    final myVote = votes[widget.prefs.deviceId]?.toString();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(prompt,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: secondary)),
        const SizedBox(height: 14),
        Text('Tap your favorite punchline (can’t vote for yourself):',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary)),
        const SizedBox(height: 12),
        for (final entry in map.entries)
          if (entry.key != widget.prefs.deviceId)
            GestureDetector(
              onTap: myVote == null
                  ? () {
                      if (isHost) {
                        _onClientAction(widget.prefs.deviceId, 'vote', {'targetId': entry.key});
                      } else {
                        widget.lanSession.sendAction('vote', {'targetId': entry.key});
                        setState(() => _votes[widget.prefs.deviceId] = entry.key);
                      }
                    }
                  : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: myVote == entry.key
                      ? widget.game.accent.withValues(alpha: 0.18)
                      : card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: myVote == entry.key ? widget.game.accent : border),
                ),
                child: Text(
                  '"${entry.value}"',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: primary),
                ),
              ),
            ),
        if (isHost && votes.isNotEmpty) ...[
          const SizedBox(height: 14),
          GlassButton.custom(
            onTap: _tally,
            width: double.infinity,
            height: 48,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.filled,
            tintColor: widget.game.accent,
            child: Text('Reveal Votes Now',
                style: TextStyle(fontWeight: FontWeight.w600, color: widget.game.accent)),
          ),
        ],
      ],
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final map = pub != null
        ? ((pub['punchlines'] as Map?)?.cast<String, dynamic>() ?? {})
        : _punchlines;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Round Results',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: primary)),
        const SizedBox(height: 12),
        for (final p in _players)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                PlayerAvatar(player: p, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('"${map[p.id] ?? "—"}"',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: primary)),
                      Text('${p.name} · ${votes.values.where((v) => v == p.id).length} votes',
                          style: TextStyle(fontSize: 12.5, color: secondary)),
                    ],
                  ),
                ),
                Text('${p.score} pts',
                    style: TextStyle(fontWeight: FontWeight.w700, color: widget.game.accent)),
              ],
            ),
          ),
        if (isHost) ...[
          const SizedBox(height: 16),
          GlassButton.custom(
            onTap: _next,
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(_round >= _maxRounds ? 'Final Standings' : 'Next Round',
                style: const TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.white)),
          ),
        ],
      ],
    );
  }
}
