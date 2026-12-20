import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/shared_prompts.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class WhoWroteThatGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const WhoWroteThatGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<WhoWroteThatGameScreen> createState() => _WhoWroteThatGameScreenState();
}

class _WhoWroteThatGameScreenState extends State<WhoWroteThatGameScreen> {
  final _rng = Random();
  final TextEditingController _ansCtrl = TextEditingController();
  late List<Player> _players;
  int _round = 1;
  final int _maxRounds = 5;
  String _prompt = '';
  // Phases: write -> guess -> reveal_author -> end
  String _phase = 'write';
  Map<String, String> _answers = {};
  List<Map<String, String>> _shuffledEntries = []; // [{authorId, text}]
  int _entryIdx = 0;
  Map<String, String> _guesses = {}; // guesserId -> guessedAuthorId
  String _roundSummary = '';

  bool get isHost => widget.lanSession.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    widget.lanSession.addListener(_onLan);
    widget.lanSession.onGameReplayed = _onReplay;
    widget.lanSession.onRoomEnded = (_) {
      if (mounted) Navigator.of(context).pop();
    };
    if (isHost) {
      widget.lanSession.onHostReceivedAction = _onClientAction;
      _startNewMatch();
    }
  }

  @override
  void dispose() {
    _ansCtrl.dispose();
    widget.lanSession.removeListener(_onLan);
    if (widget.lanSession.onGameReplayed == _onReplay) {
      widget.lanSession.onGameReplayed = null;
    }
    super.dispose();
  }

  void _onLan() {
    if (mounted && !isHost) {
      setState(() => _players = widget.lanSession.players);
    }
  }

  void _onReplay() {
    if (isHost) _startNewMatch();
  }

  void _startNewMatch() {
    for (final p in _players) {
      p.score = 0;
    }
    _round = 1;
    _startRound();
  }

  void _startRound() {
    final pool =
        widget.prefs.resolveWords('who_wrote_that', SharedPrompts.funnyPrompts);
    _prompt = pool[_rng.nextInt(pool.length)];
    _answers = {};
    _shuffledEntries = [];
    _entryIdx = 0;
    _guesses = {};
    _roundSummary = '';
    _phase = 'write';
    _ansCtrl.clear();
    _sync();
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit' && _phase == 'write') {
      final text = payload['text']?.toString().trim() ?? '';
      if (text.isEmpty) return;
      _answers[pid] = text;
      if (_answers.length >= _players.length) {
        _shuffledEntries = _answers.entries
            .map((e) => {'authorId': e.key, 'text': e.value})
            .toList()
          ..shuffle(_rng);
        _entryIdx = 0;
        _guesses = {};
        _phase = 'guess';
      }
      _sync();
    } else if (action == 'guess' && _phase == 'guess') {
      final authorId = _shuffledEntries[_entryIdx]['authorId']!;
      if (pid == authorId) return; // Author cannot guess their own
      final target = payload['targetId']?.toString() ?? '';
      if (target.isEmpty) return;
      _guesses[pid] = target;
      if (_guesses.length >= _players.length - 1) {
        _scoreEntry();
      } else {
        _sync();
      }
    }
  }

  void _scoreEntry() {
    final authorId = _shuffledEntries[_entryIdx]['authorId']!;
    final author = _players.firstWhere((p) => p.id == authorId,
        orElse: () => _players.first);
    var correctCount = 0;
    var fooledCount = 0;
    for (final e in _guesses.entries) {
      if (e.value == authorId) {
        correctCount++;
        final gIdx = _players.indexWhere((p) => p.id == e.key);
        if (gIdx >= 0) _players[gIdx].score += 1;
      } else {
        fooledCount++;
      }
    }
    // Author gets 1 pt per fooled player, but 0 if everyone guessed right!
    final authorPts = fooledCount > 0 ? fooledCount : 0;
    final aIdx = _players.indexWhere((p) => p.id == authorId);
    if (aIdx >= 0) _players[aIdx].score += authorPts;

    _roundSummary = fooledCount == 0
        ? '${author.name} was too obvious! Everyone guessed right (0 pts for author).'
        : '${author.name} fooled $fooledCount player(s) (+$authorPts pts)! $correctCount guessed right (+1 pt each).';

    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    _phase = 'reveal_author';
    _sync();
  }

  void _advanceAfterReveal() {
    if (_entryIdx + 1 < _shuffledEntries.length) {
      _entryIdx++;
      _guesses = {};
      _phase = 'guess';
      _sync();
    } else if (_round >= _maxRounds) {
      _phase = 'end';
      _sync();
    } else {
      _round++;
      _startRound();
    }
  }

  void _sync() {
    if (!isHost) return;
    final currentText =
        _shuffledEntries.isNotEmpty && _entryIdx < _shuffledEntries.length
            ? _shuffledEntries[_entryIdx]['text'] ?? ''
            : '';
    final currentAuthorId =
        _shuffledEntries.isNotEmpty && _entryIdx < _shuffledEntries.length
            ? _shuffledEntries[_entryIdx]['authorId'] ?? ''
            : '';

    widget.lanSession.pushState(
      {
        'round': _round,
        'phase': _phase,
        'prompt': _prompt,
        'submittedCount': _answers.length,
        'entryIdx': _entryIdx,
        'entryTotal': _shuffledEntries.length,
        'currentText': currentText,
        'currentAuthorId': _phase == 'reveal_author' ||
                widget.prefs.deviceId == currentAuthorId
            ? currentAuthorId
            : '',
        'authorIdPrivate': currentAuthorId,
        'guessesCount': _guesses.length,
        'summary': _roundSummary,
      },
      updatedPlayers: _players,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final chip = LokalTheme.chip(context);

    final pub = !isHost ? widget.lanSession.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'write') : _phase;
    final round =
        pub != null ? ((pub['round'] as num?)?.toInt() ?? _round) : _round;
    final prompt = pub != null ? (pub['prompt']?.toString() ?? '') : _prompt;
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _answers.length;
    final entryIdx =
        pub != null ? ((pub['entryIdx'] as num?)?.toInt() ?? 0) : _entryIdx;
    final entryTotal = pub != null
        ? ((pub['entryTotal'] as num?)?.toInt() ?? 0)
        : _shuffledEntries.length;
    final currentText = pub != null
        ? (pub['currentText']?.toString() ?? '')
        : (_shuffledEntries.isNotEmpty ? _shuffledEntries[_entryIdx]['text']! : '');
    final authorId = pub != null
        ? (pub['authorIdPrivate']?.toString() ?? '')
        : (_shuffledEntries.isNotEmpty
            ? _shuffledEntries[_entryIdx]['authorId']!
            : '');
    final guessesCount = pub != null
        ? ((pub['guessesCount'] as num?)?.toInt() ?? 0)
        : _guesses.length;
    final summary =
        pub != null ? (pub['summary']?.toString() ?? '') : _roundSummary;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Who Wrote That',
              subtitle: 'Round $round of $_maxRounds · Anonymous Answers',
              accent: widget.game.accent,
              onClose: () async {
                await widget.lanSession.leaveOrClose();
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
                    title: 'Master of Disguise!',
                    subtitle: 'Funniest bluffs & sharpest reads win.',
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
                'guess' => _buildGuess(primary, secondary, card, currentText,
                    authorId, entryIdx, entryTotal, guessesCount),
                'reveal_author' => _buildReveal(
                    primary, secondary, card, currentText, authorId, summary),
                _ => _buildWrite(primary, secondary, card, chip, prompt, subCount),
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
    int subCount,
  ) {
    final submitted = _answers.containsKey(widget.prefs.deviceId);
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
              Text('PROMPT',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.game.accent)),
              const SizedBox(height: 8),
              Text(
                prompt,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 21, fontWeight: FontWeight.w700, color: primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (!submitted) ...[
          CupertinoTextField(
            controller: _ansCtrl,
            placeholder: 'Write something funny (not too obvious!)…',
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
              final text = _ansCtrl.text.trim();
              if (text.isEmpty) return;
              _ansCtrl.clear();
              setState(() => _answers[widget.prefs.deviceId] = text);
              if (isHost) {
                _onClientAction(
                    widget.prefs.deviceId, 'submit', {'text': text});
              } else {
                widget.lanSession.sendAction('submit', {'text': text});
              }
            },
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text(
              'Submit Anonymously',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white),
            ),
          ),
        ] else
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Submitted! Waiting for others ($subCount/${_players.length})',
                style: TextStyle(fontSize: 14.5, color: secondary),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGuess(
    Color primary,
    Color secondary,
    Color card,
    String currentText,
    String authorId,
    int entryIdx,
    int entryTotal,
    int guessesCount,
  ) {
    final iAmAuthor = widget.prefs.deviceId == authorId;
    final iGuessed = _guesses.containsKey(widget.prefs.deviceId);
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
              Text('ANSWER ${entryIdx + 1} OF $entryTotal',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.game.accent)),
              const SizedBox(height: 10),
              Text(
                '"$currentText"',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (iAmAuthor)
          Center(
            child: Text(
              'This is YOUR answer! Keep a straight face ($guessesCount/${_players.length - 1} guessed)…',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, color: secondary),
            ),
          )
        else if (iGuessed)
          Center(
            child: Text(
              'Guess locked! Waiting for others ($guessesCount/${_players.length - 1})…',
              style: TextStyle(fontSize: 14.5, color: secondary),
            ),
          )
        else ...[
          Text(
            'Who wrote this?',
            style: TextStyle(
                fontSize: 14.5, fontWeight: FontWeight.w600, color: secondary),
          ),
          const SizedBox(height: 10),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            margin: EdgeInsets.zero,
            children: [
              for (final p in _players)
                if (p.id != widget.prefs.deviceId)
                  GlassListTile(
                    onTap: () {
                      setState(() => _guesses[widget.prefs.deviceId] = p.id);
                      if (isHost) {
                        _onClientAction(widget.prefs.deviceId, 'guess',
                            {'targetId': p.id});
                      } else {
                        widget.lanSession
                            .sendAction('guess', {'targetId': p.id});
                      }
                    },
                    leading: PlayerAvatar(player: p, size: 36),
                    title: Text(p.name,
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: primary)),
                    trailing: Icon(CupertinoIcons.chevron_right,
                        size: 15, color: secondary),
                  ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    Color card,
    String currentText,
    String authorId,
    String summary,
  ) {
    final author = _players.firstWhere((p) => p.id == authorId,
        orElse: () => _players.first);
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
              PlayerAvatar(player: author, size: 64),
              const SizedBox(height: 12),
              Text(
                '${author.name} wrote:',
                style: TextStyle(fontSize: 15, color: secondary),
              ),
              const SizedBox(height: 6),
              Text(
                '"$currentText"',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: primary),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  summary,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: secondary),
                ),
              ),
              const SizedBox(height: 20),
              if (isHost)
                GlassButton.custom(
                  onTap: _advanceAfterReveal,
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: const Text(
                    'Continue',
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
}
