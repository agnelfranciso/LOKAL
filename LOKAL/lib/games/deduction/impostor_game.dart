import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_deduction.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

bool isCorrectImpostorGuess(String guess, String word) =>
    guess.trim().toLowerCase() == word.trim().toLowerCase();

class ImpostorGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;
  final bool forceTimerMode;

  const ImpostorGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
    this.forceTimerMode = false,
  });

  @override
  State<ImpostorGameScreen> createState() => _ImpostorGameScreenState();
}

class _ImpostorGameScreenState extends State<ImpostorGameScreen> {
  final _rng = Random();
  final TextEditingController _guessCtrl = TextEditingController();
  late List<Player> _players;
  int _mode = 0; // 0: Classic, 1: Sus
  bool _useTimer = false;
  int _timerSeconds = 90;
  bool _showHint = true;
  bool _useVoting = true;

  // Game state
  String _phase = 'setup'; // setup, reveal, discuss, vote, result
  late WordPair _pair;
  late String _impostorId;
  int _revealIndex = 0;
  int _voteIndex = 0;
  int _secondsLeft = 90;
  Timer? _timer;
  Map<String, String> _votes = {}; // voterId -> targetId
  String? _votedOutId;
  String? _winnerText;

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;

  @override
  void initState() {
    super.initState();
    _useTimer = widget.forceTimerMode;
    _timerSeconds = widget.forceTimerMode ? 60 : 90;
    _players = widget.players.map((p) => p.copyWith()).toList();
    if (isLan) {
      final configuredMode =
          (widget.lanSession!.gameSettings['impostorMode'] as num?)?.toInt() ??
              0;
      _mode = configuredMode == 1 || configuredMode == 2 ? configuredMode : 0;
      _useTimer = _mode == 2;
      widget.lanSession!.addListener(_onLanUpdate);
      widget.lanSession!.onGameReplayed = _onLanReplay;
      widget.lanSession!.onRoomEnded = _onRoomEnded;
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _handleClientAction;
        _startNewRound();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _guessCtrl.dispose();
    if (isLan) {
      widget.lanSession!.removeListener(_onLanUpdate);
      if (widget.lanSession!.onGameReplayed == _onLanReplay) {
        widget.lanSession!.onGameReplayed = null;
      }
      if (widget.lanSession!.onRoomEnded == _onRoomEnded) {
        widget.lanSession!.onRoomEnded = null;
      }
    }
    super.dispose();
  }

  void _onLanUpdate() {
    if (!mounted || isHost) return;
    setState(() {
      _players = widget.lanSession!.players;
    });
  }

  void _onLanReplay() {
    if (!mounted) return;
    if (isHost) _startNewRound();
  }

  void _onRoomEnded(String reason) {
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _handleClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'vote' && _phase == 'vote') {
      final target = payload['targetId']?.toString() ?? '';
      if (target.isEmpty) return;
      _votes[pid] = target;
      _syncLan();
      if (_votes.length >= _players.length) {
        _tallyVotes();
      }
    } else if (action == 'impostor_guess' &&
        _phase == 'impostor_guess' &&
        pid == _impostorId) {
      _resolveImpostorGuess(payload['guess']?.toString() ?? '');
    }
    if (mounted) setState(() {});
  }

  void _startNewRound() {
    _timer?.cancel();
    final customRaw = [
      ...?widget.prefs.customWordLists['impostor'],
      ...?widget.prefs.customWordLists[widget.game.id],
    ].map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final customPairs = customRaw.map((entry) {
      final parts = entry.split('|').map((s) => s.trim()).toList();
      final word = parts[0];
      final hint = parts.length > 1 && parts[1].isNotEmpty ? parts[1] : 'Custom';
      final cat =
          parts.length > 2 && parts[2].isNotEmpty ? parts[2] : 'Custom Pack';
      return WordPair(cat, word, word, hint);
    }).toList();
    final pool = customPairs.isEmpty
        ? DeductionData.impostorPairs
        : (widget.prefs.customWordsReplaceBuiltIn
            ? customPairs
            : [...customPairs, ...DeductionData.impostorPairs]);
    _pair = pool[_rng.nextInt(pool.length)];
    _impostorId = _players[_rng.nextInt(_players.length)].id;
    _revealIndex = 0;
    _voteIndex = 0;
    _votes = {};
    _guessCtrl.clear();
    _votedOutId = null;
    _winnerText = null;
    _secondsLeft = _useTimer ? _timerSeconds : 0;
    _phase = isLan ? 'discuss' : 'reveal';
    if (isLan) {
      _startTimerIfNeeded();
      _syncLan();
      if (mounted) setState(() {});
    } else {
      setState(() {});
    }
  }

  void _startTimerIfNeeded() {
    _timer?.cancel();
    if (_useTimer) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          if (_secondsLeft > 0) {
            _secondsLeft--;
            if (isHost && isLan) _syncLan();
          } else {
            _timer?.cancel();
            if (isHost) {
              _phase = _useVoting ? 'vote' : 'result';
              if (isLan) _syncLan();
            }
          }
        });
      });
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      final isImp = p.id == _impostorId;
      priv[p.id] = {
        'isImpostor': isImp,
        'word': isImp ? (_mode == 1 ? _pair.susWord : '???') : _pair.word,
        'hint': isImp && _showHint && _mode != 1 ? _pair.hint : '',
        'category': _pair.category,
      };
    }
    final hostPriv = priv[widget.prefs.deviceId];
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'mode': _mode,
        'category': _pair.category,
        'secondsLeft': _secondsLeft,
        'votes': _votes,
        'votedOutId': _votedOutId,
        'winnerText': _winnerText,
        'impostorId': _phase == 'result' ? _impostorId : '',
        'realWord': _phase == 'result' ? _pair.word : '',
        'susWord': _phase == 'result' ? _pair.susWord : '',
      },
      privateByPlayerId: priv,
      hostPrivateState: hostPriv,
      updatedPlayers: _players,
    );
  }

  void _tallyVotes() {
    _timer?.cancel();
    final counts = <String, int>{};
    for (final t in _votes.values) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
    String? topId;
    int topCount = -1;
    for (final e in counts.entries) {
      if (e.value > topCount) {
        topCount = e.value;
        topId = e.key;
      }
    }
    _votedOutId = topId;
    final caught = topId == _impostorId;
    if (caught) {
      _winnerText = 'Caught! The Impostor gets one last guess.';
      _phase = 'impostor_guess';
    } else {
      _winnerText = 'Impostor Escaped!';
      final imp = _players.firstWhere((p) => p.id == _impostorId);
      imp.score += 2;
      _phase = 'result';
    }
    if (isLan) _syncLan();
    if (mounted) setState(() {});
  }

  void _resolveImpostorGuess(String guess) {
    if (_phase != 'impostor_guess') return;
    if (isCorrectImpostorGuess(guess, _pair.word)) {
      _winnerText = 'Impostor Guessed the Word!';
      _players.firstWhere((p) => p.id == _impostorId).score += 2;
    } else {
      _winnerText = 'Crew Caught the Impostor!';
      for (final p in _players) {
        if (p.id != _impostorId) p.score += 1;
      }
    }
    _phase = 'result';
    _guessCtrl.clear();
    if (isLan) _syncLan();
    if (mounted) setState(() {});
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
    final mode = pub != null ? ((pub['mode'] as num?)?.toInt() ?? 0) : _mode;
    final secondsLeft = pub != null
        ? ((pub['secondsLeft'] as num?)?.toInt() ?? 0)
        : _secondsLeft;
    final votes = pub != null
        ? ((pub['votes'] as Map?)?.cast<String, dynamic>() ?? {})
        : _votes;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: widget.game.title,
              subtitle: mode == 1
                  ? 'Sus Mode'
                  : (mode == 2 ? 'Timer Mode' : 'Classic Mode'),
              accent: widget.game.accent,
              onClose: () async {
                if (isLan && isHost) {
                  await widget.lanSession!.leaveOrClose();
                } else if (isLan) {
                  await widget.lanSession!.leaveOrClose();
                }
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
                'setup' => _buildSetup(primary, secondary, card, border),
                'reveal' => _buildPassReveal(primary, secondary),
                'discuss' => _buildDiscuss(
                    primary, secondary, card, border, mode, secondsLeft),
                'vote' => _buildVote(primary, secondary, card, border, votes),
                'impostor_guess' =>
                  _buildImpostorGuess(primary, secondary, card, pub),
                _ => _buildResult(primary, secondary, card, border, pub),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetup(Color primary, Color secondary, Color card, Color border) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'WORD MODE',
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
            GlassSegment(label: 'Classic'),
            GlassSegment(label: 'Sus Mode'),
          ],
          selectedIndex: _mode,
          onSegmentSelected: (idx) => setState(() => _mode = idx),
        ),
        const SizedBox(height: 16),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            GlassListTile(
              title: Text('Category Hint for Impostor',
                  style:
                      TextStyle(fontWeight: FontWeight.w600, color: primary)),
              subtitle: Text('Helps Impostor blend in during Classic mode',
                  style: TextStyle(fontSize: 12, color: secondary)),
              trailing: GlassSwitch(
                value: _showHint,
                onChanged: (v) => setState(() => _showHint = v),
              ),
            ),
            GlassListTile(
              title: Text('Discussion Timer',
                  style:
                      TextStyle(fontWeight: FontWeight.w600, color: primary)),
              subtitle: Text(
                  _useTimer
                      ? '${_timerSeconds}s countdown'
                      : 'No timer (unlimited)',
                  style: TextStyle(fontSize: 12, color: secondary)),
              trailing: GlassSwitch(
                value: _useTimer,
                onChanged: (v) => setState(() => _useTimer = v),
              ),
            ),
            if (_useTimer)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: GlassSegmentedControl(
                  segments: const [
                    GlassSegment(label: '60s'),
                    GlassSegment(label: '90s'),
                    GlassSegment(label: '120s'),
                  ],
                  selectedIndex:
                      _timerSeconds == 60 ? 0 : (_timerSeconds == 90 ? 1 : 2),
                  onSegmentSelected: (i) => setState(
                      () => _timerSeconds = i == 0 ? 60 : (i == 1 ? 90 : 120)),
                ),
              ),
            GlassListTile(
              title: Text('In-App Voting',
                  style:
                      TextStyle(fontWeight: FontWeight.w600, color: primary)),
              subtitle: Text(
                  _useVoting
                      ? 'Vote inside LOKAL after clues'
                      : 'Vote IRL & reveal Impostor directly',
                  style: TextStyle(fontSize: 12, color: secondary)),
              trailing: GlassSwitch(
                value: _useVoting,
                onChanged: (v) => setState(() => _useVoting = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        GlassButton.custom(
          onTap: _startNewRound,
          width: double.infinity,
          height: 52,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: widget.game.accent,
          child: const Text(
            'Deal Secret Words',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPassReveal(Color primary, Color secondary) {
    final p = _players[_revealIndex];
    final isImp = p.id == _impostorId;
    final word = isImp ? (_mode == 1 ? _pair.susWord : 'IMPOSTOR') : _pair.word;

    return PassDeviceCurtain(
      player: p,
      instruction: 'Tap to see your secret word for this round',
      accent: widget.game.accent,
      nextButtonLabel: _revealIndex + 1 < _players.length
          ? 'Hide & Pass to Next Player'
          : 'Hide & Start Discussion',
      revealedContent: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _pair.category.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: widget.game.accent,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            word,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: isImp && _mode != 1 ? LokalTheme.red : primary,
            ),
          ),
          if (isImp && _mode == 1) ...[
            const SizedBox(height: 6),
            Text(
              'Blend in! You might have the Sus word or the real one.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: secondary),
            ),
          ] else if (isImp && _showHint) ...[
            const SizedBox(height: 8),
            Text(
              'Hint: ${_pair.hint}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: secondary),
            ),
          ],
        ],
      ),
      onDone: () {
        if (_revealIndex + 1 < _players.length) {
          setState(() => _revealIndex++);
        } else {
          setState(() => _phase = 'discuss');
          _startTimerIfNeeded();
        }
      },
    );
  }

  Widget _buildDiscuss(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    int mode,
    int secondsLeft,
  ) {
    final myPriv = isLan ? widget.lanSession!.privateState : null;
    final myIsImp = myPriv?['isImpostor'] == true;
    final myWord = myPriv?['word']?.toString() ?? _pair.word;
    final myHint = myPriv?['hint']?.toString() ?? '';
    final cat = myPriv?['category']?.toString() ?? _pair.category;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          if (isLan) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: widget.game.accent.withValues(alpha: 0.4)),
              ),
              child: Column(
                children: [
                  Text(
                    'YOUR SECRET ($cat)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: widget.game.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    myIsImp && mode != 1 ? 'YOU ARE THE IMPOSTOR' : myWord,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: myIsImp && mode != 1 ? LokalTheme.red : primary,
                    ),
                  ),
                  if (myHint.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Hint: $myHint',
                        style: TextStyle(fontSize: 13, color: secondary)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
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
                  Icon(CupertinoIcons.chat_bubble_2_fill,
                      size: 42, color: widget.game.accent),
                  const SizedBox(height: 14),
                  Text(
                    'Give One-Word Clues',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Go around the circle saying one related word without exposing the secret.',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 14, height: 1.4, color: secondary),
                  ),
                  if (_useTimer) ...[
                    const SizedBox(height: 22),
                    Text(
                      '${secondsLeft}s',
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                        color: secondsLeft <= 10
                            ? LokalTheme.red
                            : widget.game.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (isHost)
            GlassButton.custom(
              onTap: () {
                _timer?.cancel();
                setState(() => _phase = _useVoting ? 'vote' : 'result');
                _syncLan();
              },
              width: double.infinity,
              height: 52,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: Text(
                _useVoting ? 'Go to Vote' : 'Reveal Impostor',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white,
                ),
              ),
            )
          else
            Text('Host will start voting when ready…',
                style: TextStyle(fontSize: 13, color: secondary)),
        ],
      ),
    );
  }

  Widget _buildVote(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic> votes,
  ) {
    final myVote = isLan ? votes[widget.prefs.deviceId]?.toString() : null;
    final currentVoter = !isLan ? _players[_voteIndex % _players.length] : null;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!isLan && currentVoter != null) ...[
          Row(
            children: [
              PlayerAvatar(player: currentVoter, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${currentVoter.name}’s Vote',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    Text(
                      'Vote ${_voteIndex + 1} of ${_players.length} · Tap who you suspect',
                      style: TextStyle(fontSize: 12.5, color: secondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ] else ...[
          Text(
            'Tap who you think is the Impostor (${votes.length}/${_players.length} voted)',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: primary),
          ),
          const SizedBox(height: 14),
        ],
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final p in _players)
              GlassListTile(
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (isLan) {
                    if (isHost) {
                      _votes[widget.prefs.deviceId] = p.id;
                      _syncLan();
                      if (_votes.length >= _players.length) _tallyVotes();
                    } else {
                      widget.lanSession!.sendAction('vote', {'targetId': p.id});
                    }
                  } else {
                    _votes[currentVoter!.id] = p.id;
                    if (_voteIndex + 1 < _players.length) {
                      setState(() => _voteIndex++);
                    } else {
                      _tallyVotes();
                    }
                  }
                },
                leading: PlayerAvatar(player: p, size: 38),
                title: Text(p.name,
                    style:
                        TextStyle(fontWeight: FontWeight.w600, color: primary)),
                trailing: myVote == p.id
                    ? Icon(CupertinoIcons.checkmark_circle_fill,
                        color: widget.game.accent)
                    : Icon(CupertinoIcons.chevron_right,
                        size: 15, color: secondary),
              ),
          ],
        ),
        if (isLan && isHost && votes.isNotEmpty) ...[
          const SizedBox(height: 20),
          GlassButton.custom(
            onTap: _tallyVotes,
            width: double.infinity,
            height: 48,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.filled,
            tintColor: widget.game.accent,
            child: Text(
              'Reveal Results Now',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: widget.game.accent,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildImpostorGuess(
    Color primary,
    Color secondary,
    Color card,
    Map<String, dynamic>? pub,
  ) {
    final votedOutId =
        pub?['votedOutId']?.toString() ?? _votedOutId ?? _impostorId;
    final votedOut = _players.firstWhere((p) => p.id == votedOutId);
    final canGuess =
        !isLan || widget.lanSession!.privateState['isImpostor'] == true;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'The group caught ${votedOut.name}!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            canGuess
                ? (isLan
                    ? 'Guess the secret word to steal the round.'
                    : 'Pass the phone to the Impostor for one final guess.')
                : 'Waiting for the Impostor’s final guess…',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: secondary),
          ),
          if (canGuess) ...[
            const SizedBox(height: 20),
            CupertinoTextField(
              controller: _guessCtrl,
              placeholder: 'Secret word',
              style: TextStyle(color: primary, fontSize: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(16),
              ),
              onSubmitted: (_) => _submitImpostorGuess(),
            ),
            const SizedBox(height: 14),
            GlassButton.custom(
              onTap: _submitImpostorGuess,
              width: double.infinity,
              height: 52,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text(
                'Lock In Final Guess',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _submitImpostorGuess() {
    final guess = _guessCtrl.text.trim();
    if (guess.isEmpty) return;
    if (isLan && !isHost) {
      widget.lanSession!.sendAction('impostor_guess', {'guess': guess});
    } else {
      _resolveImpostorGuess(guess);
    }
  }

  Widget _buildResult(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final impId =
        pub != null ? pub['impostorId']?.toString() ?? '' : _impostorId;
    final imp =
        _players.firstWhere((p) => p.id == impId, orElse: () => _players.first);
    final realW = pub != null ? pub['realWord']?.toString() ?? '' : _pair.word;
    final susW = pub != null ? pub['susWord']?.toString() ?? '' : _pair.susWord;
    final title = pub != null
        ? (pub['winnerText']?.toString() ?? 'Round Over')
        : (_winnerText ?? 'Round Over');

    return GameEndView(
      title: title,
      subtitle: 'Impostor: ${imp.name} · Secret Word: $realW'
          '${_mode == 1 ? ' (Sus: $susW)' : ''}',
      accent: widget.game.accent,
      players: _players,
      canReplay: isHost,
      onReplay: () {
        if (isLan) {
          widget.lanSession!.triggerReplay();
        } else {
          _startNewRound();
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
