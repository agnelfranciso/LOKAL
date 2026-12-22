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

class FakeItGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const FakeItGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<FakeItGameScreen> createState() => _FakeItGameScreenState();
}

class _FakeItGameScreenState extends State<FakeItGameScreen> {
  final _rng = Random();
  final TextEditingController _ansCtrl = TextEditingController();
  late List<Player> _players;
  late FakeItPrompt _prompt;
  late String _fakerId;
  String _phase = 'answer'; // answer, vote, result
  int _passIdx = 0;
  bool _passRevealed = false;
  Map<String, String> _answers = {};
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
    _ansCtrl.dispose();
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
    if (isHost) _newRound();
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit_answer' && _phase == 'answer') {
      final ans = payload['answer']?.toString().trim() ?? '';
      if (ans.isEmpty) return;
      _answers[pid] = ans;
      if (_answers.length >= _players.length) {
        _phase = 'vote';
      }
      _syncLan();
    } else if (action == 'vote' && _phase == 'vote') {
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

  void _newRound() {
    _prompt = DeductionData
        .fakeItPrompts[_rng.nextInt(DeductionData.fakeItPrompts.length)];
    _fakerId = _players[_rng.nextInt(_players.length)].id;
    _answers = {};
    _votes = {};
    _passIdx = 0;
    _passRevealed = false;
    _winner = '';
    _ansCtrl.clear();
    _phase = 'answer';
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
      final isFaker = p.id == _fakerId;
      priv[p.id] = {
        'question': isFaker ? _prompt.fakeQuestion : _prompt.realQuestion,
      };
    }
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'realQuestion': _phase != 'answer' ? _prompt.realQuestion : '',
        'fakeQuestion': _phase == 'result' ? _prompt.fakeQuestion : '',
        'answers': _phase != 'answer' ? _answers : <String, String>{},
        'submittedCount': _answers.length,
        'votes': _votes,
        'winner': _winner,
        'fakerId': _phase == 'result' ? _fakerId : '',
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
    if (topId == _fakerId) {
      _winner = 'Faker Caught!';
      for (final p in _players) {
        if (p.id != _fakerId) p.score += 1;
      }
    } else {
      _winner = 'Faker Blended In!';
      _players.firstWhere((p) => p.id == _fakerId).score += 2;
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
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'answer') : _phase;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Fake It',
              subtitle: 'Spot the Mismatched Answer',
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
                'answer' =>
                  _buildAnswer(primary, secondary, card, border, chip, pub),
                'vote' => _buildVote(primary, secondary, card, border, pub),
                _ => _buildResult(pub),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswer(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Color chip,
    Map<String, dynamic>? pub,
  ) {
    if (!isLan) {
      final p = _players[_passIdx];
      final q = p.id == _fakerId ? _prompt.fakeQuestion : _prompt.realQuestion;
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (constraints.maxHeight - 40).clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                PlayerAvatar(player: p, size: 60),
                const SizedBox(height: 10),
                Text(
                  'Pass phone to ${p.name}',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: primary),
                ),
                const SizedBox(height: 6),
                Text(
                  _passRevealed
                      ? 'Read your question and type your answer'
                      : 'Make sure only ${p.name} is looking at the screen',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: secondary),
                ),
                const SizedBox(height: 18),
                if (!_passRevealed)
                  GlassButton.custom(
                    onTap: () => setState(() => _passRevealed = true),
                    width: double.infinity,
                    height: 54,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: widget.game.accent,
                    child: const Text(
                      'Reveal My Question',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.white),
                    ),
                  )
                else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: widget.game.accent.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      children: [
                        Text(q,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: primary)),
                        const SizedBox(height: 16),
                        CupertinoTextField(
                          controller: _ansCtrl,
                          placeholder: 'Type your short answer…',
                          style: TextStyle(color: primary, fontSize: 16),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: chip,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassButton.custom(
                    onTap: () {
                      final ans = _ansCtrl.text.trim().isEmpty
                          ? '(No answer)'
                          : _ansCtrl.text.trim();
                      _answers[p.id] = ans;
                      _ansCtrl.clear();
                      _passRevealed = false;
                      if (_passIdx + 1 < _players.length) {
                        setState(() => _passIdx++);
                      } else {
                        setState(() => _phase = 'vote');
                      }
                    },
                    width: double.infinity,
                    height: 52,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: widget.game.accent,
                    child: Text(
                      _passIdx + 1 < _players.length
                          ? 'Save & Pass to Next Player'
                          : 'Reveal All Answers',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.white),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final myQ = widget.lanSession!.privateState['question']?.toString() ?? '';
    final submitted = _answers.containsKey(widget.prefs.deviceId);
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _answers.length;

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
              border:
                  Border.all(color: widget.game.accent.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text('YOUR QUESTION',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: widget.game.accent)),
                const SizedBox(height: 8),
                Text(myQ,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: primary)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (!submitted) ...[
            CupertinoTextField(
              controller: _ansCtrl,
              placeholder: 'Type your short answer…',
              style: TextStyle(color: primary, fontSize: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                  color: chip, borderRadius: BorderRadius.circular(14)),
            ),
            const SizedBox(height: 14),
            GlassButton.custom(
              onTap: () {
                final text = _ansCtrl.text.trim();
                if (text.isEmpty) return;
                if (isHost) {
                  _onClientAction(
                      widget.prefs.deviceId, 'submit_answer', {'answer': text});
                  setState(() {});
                } else {
                  widget.lanSession!
                      .sendAction('submit_answer', {'answer': text});
                  setState(() => _answers[widget.prefs.deviceId] = text);
                }
              },
              width: double.infinity,
              height: 50,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text('Submit Answer',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white)),
            ),
          ] else
            Text(
                'Answer submitted! Waiting for others ($subCount/${_players.length})…',
                style: TextStyle(fontSize: 14, color: secondary)),
        ],
      ),
    );
  }

  Widget _buildVote(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final realQ = pub != null
        ? pub['realQuestion']?.toString() ?? ''
        : _prompt.realQuestion;
    final answers = pub != null
        ? ((pub['answers'] as Map?)?.cast<String, dynamic>() ?? {})
        : _answers;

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
              Text('THE REAL QUESTION WAS:',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.game.accent)),
              const SizedBox(height: 6),
              Text(realQ,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primary)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Tap who had to FAKE IT:',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: secondary)),
        const SizedBox(height: 10),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                onTap: () {
                  if (isLan) {
                    if (isHost) {
                      _onClientAction(
                          widget.prefs.deviceId, 'vote', {'targetId': p.id});
                    } else {
                      widget.lanSession!.sendAction('vote', {'targetId': p.id});
                    }
                  } else {
                    _votes['group'] = p.id;
                    _tally();
                  }
                },
                leading: PlayerAvatar(player: p, size: 36),
                title: Text('"${answers[p.id] ?? "—"}"',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: primary)),
                subtitle: Text(p.name,
                    style: TextStyle(fontSize: 12.5, color: secondary)),
                trailing: Icon(CupertinoIcons.chevron_right,
                    size: 15, color: secondary),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult(Map<String, dynamic>? pub) {
    final fakerId = pub != null ? pub['fakerId']?.toString() ?? '' : _fakerId;
    final faker = _players.firstWhere((p) => p.id == fakerId,
        orElse: () => _players.first);
    final fakeQ = pub != null
        ? pub['fakeQuestion']?.toString() ?? ''
        : _prompt.fakeQuestion;
    final win =
        pub != null ? pub['winner']?.toString() ?? 'Round Over' : _winner;

    return GameEndView(
      title: win,
      subtitle: '${faker.name} had the fake question:\n"$fakeQ"',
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
