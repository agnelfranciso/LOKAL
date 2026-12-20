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

class GoBigGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const GoBigGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<GoBigGameScreen> createState() => _GoBigGameScreenState();
}

class _GoBigGameScreenState extends State<GoBigGameScreen> {
  final _rng = Random();
  final TextEditingController _ctrl = TextEditingController();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 5;
  int _passIdx = 0;
  String _prompt = '';
  String _phase = 'answer'; // answer, judge, finished
  Map<String, String> _answers = {};
  Map<String, String> _votes = {};

  static const _fallbackPrompts = [
    'Biggest animal you think you could carry for 10 steps?',
    'Most expensive single item within 20 feet of you right now?',
    'Largest object that could realistically fit inside a backpack?',
    'Highest number of pushups you could do without stopping?',
    'Heaviest thing you have ever lifted by yourself?',
    'Longest distance you have ever walked in a single day?',
    'Biggest crowd or venue you have ever been in?',
    'Tallest landmark or building you have ever seen in person?',
    'Largest meal or food challenge you could finish in 15 minutes?',
    'Fastest speed you have ever traveled in anything?',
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
        _newPrompt();
      }
    } else {
      _newPrompt();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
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
      _newPrompt();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit' && _phase == 'answer') {
      final ans = payload['text']?.toString().trim() ?? '';
      if (ans.isEmpty) return;
      _answers[pid] = ans;
      if (_answers.length >= _players.length) {
        _phase = 'judge';
      }
      _syncLan();
    } else if (action == 'vote' && _phase == 'judge') {
      final target = payload['targetId']?.toString() ?? '';
      if (target.isEmpty) return;
      _votes[pid] = target;
      if (_votes.length >= _players.length) {
        _tallyRound();
      } else {
        _syncLan();
      }
    }
  }

  void _newPrompt() {
    final pool = [
      ..._fallbackPrompts,
      ...ClassicsData.goBigCategories
          .map((c) => 'Give the BIGGEST answer for: $c'),
    ];
    _prompt = pool[_rng.nextInt(pool.length)];
    _answers = {};
    _votes = {};
    _passIdx = 0;
    _phase = 'answer';
    _ctrl.clear();
    if (isLan) _syncLan();
    setState(() {});
  }

  void _submitLocalAnswer() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
    _answers[_players[_passIdx].id] = text;
    _ctrl.clear();
    if (_passIdx + 1 < _players.length) {
      setState(() => _passIdx++);
    } else {
      setState(() => _phase = 'judge');
    }
  }

  void _awardWinner(String winnerId) {
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    final idx = _players.indexWhere((p) => p.id == winnerId);
    if (idx >= 0) _players[idx].score += 1;
    if (_round >= _maxRounds) {
      _phase = 'finished';
      if (isLan) _syncLan();
      setState(() {});
    } else {
      _round++;
      _newPrompt();
    }
  }

  void _tallyRound() {
    final counts = <String, int>{};
    for (final v in _votes.values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    var best = -1;
    String? topId;
    for (final e in counts.entries) {
      if (e.value > best) {
        best = e.value;
        topId = e.key;
      }
    }
    if (topId != null) {
      _awardWinner(topId);
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    widget.lanSession!.pushState(
      {
        'prompt': _prompt,
        'round': _round,
        'phase': _phase,
        'answers': _phase == 'judge' ? _answers : <String, String>{},
        'submittedCount': _answers.length,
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
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'answer') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final prompt = pub != null ? (pub['prompt']?.toString() ?? '') : _prompt;
    final answers = pub != null
        ? ((pub['answers'] as Map?)?.cast<String, dynamic>() ?? {})
        : _answers;
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _answers.length;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Go Big',
              subtitle: 'Round $round of $_maxRounds · Biggest Answer Wins',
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
                'finished' => GameEndView(
                    title: 'Go Big Champion!',
                    subtitle: 'Biggest, boldest answers took the crown.',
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
                'judge' => _buildJudge(
                    primary, secondary, card, border, prompt, answers, votes),
                _ => _buildAnswer(
                    primary, secondary, card, border, chip, prompt, subCount),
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
    String prompt,
    int subCount,
  ) {
    final active = _players[_passIdx];
    final lanSubmitted = isLan && _answers.containsKey(widget.prefs.deviceId);

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                'GO BIG PROMPT',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: widget.game.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                prompt,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (!isLan) ...[
          Row(
            children: [
              PlayerAvatar(player: active, size: 36),
              const SizedBox(width: 10),
              Text(
                '${active.name}’s Answer (${_passIdx + 1}/${_players.length})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CupertinoTextField(
            controller: _ctrl,
            placeholder: 'Type your biggest answer…',
            style: TextStyle(color: primary, fontSize: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(14),
            ),
            onSubmitted: (_) => _submitLocalAnswer(),
          ),
          const SizedBox(height: 12),
          GlassButton.custom(
            onTap: _submitLocalAnswer,
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              _passIdx + 1 < _players.length
                  ? 'Lock In & Pass'
                  : 'Reveal & Pick Biggest!',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ] else if (!lanSubmitted) ...[
          CupertinoTextField(
            controller: _ctrl,
            placeholder: 'Type your biggest answer…',
            style: TextStyle(color: primary, fontSize: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(height: 12),
          GlassButton.custom(
            onTap: () {
              final text = _ctrl.text.trim();
              if (text.isEmpty) return;
              _ctrl.clear();
              if (isHost) {
                _onClientAction(
                    widget.prefs.deviceId, 'submit', {'text': text});
              } else {
                widget.lanSession!.sendAction('submit', {'text': text});
              }
              setState(() {});
            },
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text(
              'Lock In Answer',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ] else
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Answer locked in! Waiting for others ($subCount/${_players.length})',
                style: TextStyle(fontSize: 14.5, color: secondary),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildJudge(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    String prompt,
    Map<String, dynamic> answers,
    Map<String, dynamic> votes,
  ) {
    final alreadyVoted = isLan && votes.containsKey(widget.prefs.deviceId);
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          prompt,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          alreadyVoted
              ? 'Vote cast! Waiting for others (${votes.length}/${_players.length})'
              : 'Tap whose answer is the BIGGEST!',
          style: TextStyle(fontSize: 13.5, color: secondary),
        ),
        const SizedBox(height: 14),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                onTap: alreadyVoted
                    ? null
                    : () {
                        if (isLan) {
                          if (isHost) {
                            _onClientAction(widget.prefs.deviceId, 'vote',
                                {'targetId': p.id});
                          } else {
                            widget.lanSession!
                                .sendAction('vote', {'targetId': p.id});
                          }
                        } else {
                          _awardWinner(p.id);
                        }
                      },
                leading: PlayerAvatar(player: p, size: 36),
                title: Text(
                  answers[p.id]?.toString() ?? '—',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                subtitle: Text(
                  p.name,
                  style: TextStyle(fontSize: 12.5, color: secondary),
                ),
                trailing: Icon(CupertinoIcons.arrow_up_circle_fill,
                    size: 20, color: widget.game.accent),
              ),
          ],
        ),
      ],
    );
  }
}
