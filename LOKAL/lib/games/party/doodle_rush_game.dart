import 'dart:async';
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

class DoodleStroke {
  final String id;
  final int colorValue;
  final double width;
  final List<Offset> points; // Normalized 0..1 coordinates

  const DoodleStroke({
    required this.id,
    required this.colorValue,
    required this.width,
    required this.points,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'c': colorValue,
        'w': width,
        'p': points.map((o) => [o.dx, o.dy]).toList(),
      };

  static DoodleStroke fromJson(Map<String, dynamic> m) {
    final rawPts = (m['p'] as List?) ?? const [];
    final pts = <Offset>[];
    for (final item in rawPts) {
      if (item is List && item.length >= 2) {
        pts.add(Offset(
          (item[0] as num).toDouble(),
          (item[1] as num).toDouble(),
        ));
      }
    }
    return DoodleStroke(
      id: m['id']?.toString() ?? '',
      colorValue: (m['c'] as num?)?.toInt() ?? 0xFFFFFFFF,
      width: (m['w'] as num?)?.toDouble() ?? 4.0,
      points: pts,
    );
  }
}

class DoodleChatMsg {
  final String sender;
  final String text;
  final String kind; // 'guess', 'correct', 'close', 'system'

  const DoodleChatMsg({
    required this.sender,
    required this.text,
    this.kind = 'guess',
  });

  Map<String, dynamic> toJson() => {'s': sender, 't': text, 'k': kind};

  static DoodleChatMsg fromJson(Map<String, dynamic> m) => DoodleChatMsg(
        sender: m['s']?.toString() ?? '',
        text: m['t']?.toString() ?? '',
        kind: m['k']?.toString() ?? 'guess',
      );
}

class DoodleRushGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const DoodleRushGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<DoodleRushGameScreen> createState() => _DoodleRushGameScreenState();
}

class _DoodleRushGameScreenState extends State<DoodleRushGameScreen> {
  static const _palette = <Color>[
    CupertinoColors.white,
    Color(0xFFFF3B30),
    Color(0xFFFF9500),
    Color(0xFFFFCC00),
    Color(0xFF30D158),
    Color(0xFF0A84FF),
    Color(0xFFBF5AF2),
    Color(0xFF1C1C1E), // Eraser (canvas bg)
  ];

  final _rng = Random();
  final _guessCtrl = TextEditingController();
  late List<Player> _players;

  // Host state
  int _round = 1;
  final int _maxRounds = 3;
  int _artistIdx = 0;
  String _phase = 'choose'; // choose, draw, reveal, end
  int _secondsLeft = 12;
  Timer? _timer;
  List<String> _wordPool = [];
  List<String> _choices = [];
  String _secretWord = '';
  Set<int> _revealedIndices = {};
  List<DoodleStroke> _strokes = [];
  final Set<String> _guessedPlayerIds = {};
  final List<DoodleChatMsg> _chat = [];

  // Local artist brush state
  Color _brushColor = CupertinoColors.white;
  double _brushWidth = 5.0;
  int _strokeSeq = 0;
  DoodleStroke? _activeLocalStroke;
  String _lastPhaseSeen = '';
  String _lastArtistSeen = '';
  DateTime _lastSyncTime = DateTime.fromMillisecondsSinceEpoch(0);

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
      _startMatch();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _guessCtrl.dispose();
    widget.lanSession.removeListener(_onLan);
    if (widget.lanSession.onGameReplayed == _onReplay) {
      widget.lanSession.onGameReplayed = null;
    }
    super.dispose();
  }

  void _onLan() {
    if (!mounted || isHost) return;
    final pub = widget.lanSession.publicState;
    final phase = pub['phase']?.toString() ?? 'choose';
    final artistId = pub['artistId']?.toString() ?? '';
    setState(() {
      _players = widget.lanSession.players;
      if (phase != _lastPhaseSeen || artistId != _lastArtistSeen) {
        _lastPhaseSeen = phase;
        _lastArtistSeen = artistId;
        _activeLocalStroke = null;
        if (phase == 'choose') _guessCtrl.clear();
      }
    });
  }

  void _onReplay() {
    if (isHost) _startMatch();
  }

  void _startMatch() {
    for (final p in _players) {
      p.score = 0;
    }
    _wordPool = List<String>.from(
      widget.prefs.resolveWords('doodle_rush', SharedPrompts.actingWords),
    )..shuffle(_rng);
    _round = 1;
    _artistIdx = 0;
    _startChoosePhase();
  }

  void _startChoosePhase() {
    _timer?.cancel();
    _phase = 'choose';
    _secondsLeft = 12;
    _strokes = [];
    _activeLocalStroke = null;
    _guessedPlayerIds.clear();
    _revealedIndices = {};
    _secretWord = '';
    _chat.clear();

    if (_wordPool.length < 3) {
      _wordPool = List<String>.from(
        widget.prefs.resolveWords('doodle_rush', SharedPrompts.actingWords),
      )..shuffle(_rng);
    }
    _choices = [
      _wordPool.removeLast(),
      _wordPool.removeLast(),
      _wordPool.removeLast(),
    ];
    _chat.add(DoodleChatMsg(
      sender: 'Doodle',
      text: '${_players[_artistIdx].name} is picking a word…',
      kind: 'system',
    ));
    _sync();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != 'choose') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        _sync();
      } else {
        _pickWord(_choices[_rng.nextInt(_choices.length)]);
      }
    });
  }

  void _pickWord(String word) {
    _timer?.cancel();
    _secretWord = word;
    _phase = 'draw';
    _secondsLeft = 80;
    _strokes = [];
    _activeLocalStroke = null;
    _guessedPlayerIds.clear();
    _revealedIndices = {};
    _chat.add(DoodleChatMsg(
      sender: 'Doodle',
      text: '${_players[_artistIdx].name} is drawing! Type your guesses.',
      kind: 'system',
    ));
    _sync();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != 'draw') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        if (_secondsLeft == 45 || _secondsLeft == 20) {
          _revealRandomHint();
        }
        _sync();
      } else {
        _secondsLeft = 0;
        _endDrawPhase();
      }
    });
  }

  void _revealRandomHint() {
    final candidates = <int>[];
    for (var i = 0; i < _secretWord.length; i++) {
      if (_secretWord[i] != ' ' && !_revealedIndices.contains(i)) {
        candidates.add(i);
      }
    }
    if (candidates.length > 1) {
      _revealedIndices.add(candidates[_rng.nextInt(candidates.length)]);
    }
  }

  String _maskedWord() {
    final buf = StringBuffer();
    for (var i = 0; i < _secretWord.length; i++) {
      final ch = _secretWord[i];
      if (ch == ' ') {
        buf.write('   ');
      } else if (_revealedIndices.contains(i)) {
        buf.write('$ch ');
      } else {
        buf.write('_ ');
      }
    }
    return buf.toString().trimRight();
  }

  void _endDrawPhase() {
    _timer?.cancel();
    _phase = 'reveal';
    _activeLocalStroke = null;
    _secondsLeft = 4;
    _chat.add(DoodleChatMsg(
      sender: 'Doodle',
      text: 'The word was: $_secretWord',
      kind: 'system',
    ));
    _sync();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != 'reveal') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        _sync();
      } else {
        _timer?.cancel();
        _advanceTurn();
      }
    });
  }

  void _advanceTurn() {
    if (_artistIdx + 1 < _players.length) {
      _artistIdx++;
      _startChoosePhase();
    } else if (_round < _maxRounds) {
      _round++;
      _artistIdx = 0;
      _startChoosePhase();
    } else {
      _phase = 'end';
      _sync();
    }
  }

  int _editDistance(String a, String b) {
    final dp = List.generate(
      a.length + 1,
      (i) => List<int>.filled(b.length + 1, 0),
    );
    for (var i = 0; i <= a.length; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= b.length; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        dp[i][j] = [
          dp[i - 1][j] + 1,
          dp[i][j - 1] + 1,
          dp[i - 1][j - 1] + cost,
        ].reduce(min);
      }
    }
    return dp[a.length][b.length];
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    final artist = _players[_artistIdx];
    if (_phase == 'choose' && pid == artist.id && action == 'choose_word') {
      final word = payload['word']?.toString() ?? '';
      if (_choices.contains(word)) {
        _pickWord(word);
      }
      return;
    }

    if (_phase != 'draw') return;

    if (pid == artist.id) {
      if (action == 'upsert_stroke') {
        final raw = payload['stroke'];
        if (raw is Map) {
          final st = DoodleStroke.fromJson(raw.cast<String, dynamic>());
          if (st.id.isNotEmpty) {
            final idx = _strokes.indexWhere((e) => e.id == st.id);
            if (idx >= 0) {
              _strokes[idx] = st;
            } else {
              _strokes.add(st);
            }
            _sync();
          }
        }
      } else if (action == 'clear') {
        _strokes = [];
        _sync();
      } else if (action == 'undo') {
        if (_strokes.isNotEmpty) {
          _strokes.removeLast();
          _sync();
        }
      }
      return;
    }

    if (action == 'guess' && !_guessedPlayerIds.contains(pid)) {
      final raw = (payload['text']?.toString() ?? '').trim();
      if (raw.isEmpty) return;
      final sender = _players.firstWhere(
        (p) => p.id == pid,
        orElse: () => artist,
      );
      final target = _secretWord.trim().toLowerCase();
      final attempt = raw.toLowerCase();

      if (attempt == target) {
        final isFirst = _guessedPlayerIds.isEmpty;
        _guessedPlayerIds.add(pid);
        final pts = 100 + (_secondsLeft * 3) + (isFirst ? 40 : 0);
        sender.score += pts;
        artist.score += 50;
        _chat.add(DoodleChatMsg(
          sender: sender.name,
          text: '${sender.name} guessed the word! (+$pts)',
          kind: 'correct',
        ));
        if (_chat.length > 30) _chat.removeAt(0);

        final totalGuessers = _players.length - 1;
        if (_guessedPlayerIds.length >= totalGuessers && totalGuessers > 0) {
          _endDrawPhase();
        } else {
          _sync();
        }
      } else {
        final dist = _editDistance(attempt, target);
        final isClose = target.length >= 4 && dist <= 2;
        _chat.add(DoodleChatMsg(
          sender: sender.name,
          text: isClose ? '$raw  (Close!)' : raw,
          kind: isClose ? 'close' : 'guess',
        ));
        if (_chat.length > 30) _chat.removeAt(0);
        _sync();
      }
    }
  }

  void _sync() {
    final artist = _players[_artistIdx];
    final pub = {
      'phase': _phase,
      'round': _round,
      'maxRounds': _maxRounds,
      'artistId': artist.id,
      'artistName': artist.name,
      'secondsLeft': _secondsLeft,
      'maskedWord': _phase == 'draw' ? _maskedWord() : _secretWord,
      'wordLength': _secretWord.length,
      'strokes': _strokes.map((s) => s.toJson()).toList(),
      'guessedIds': _guessedPlayerIds.toList(),
      'chat': _chat.map((c) => c.toJson()).toList(),
    };

    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      if (p.id == artist.id) {
        priv[p.id] = {
          'choices': _choices,
          'secretWord': _secretWord,
        };
      } else {
        priv[p.id] = {};
      }
    }

    widget.lanSession.pushState(
      pub,
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.lanSession.localPlayerId],
      updatedPlayers: _players,
    );
    if (mounted) setState(() {});
  }

  void _dispatch(String action, Map<String, dynamic> payload) {
    final myId = widget.lanSession.localPlayerId;
    if (isHost) {
      _onClientAction(myId, action, payload);
    } else {
      widget.lanSession.sendAction(action, payload);
    }
  }

  void _sendStrokeToHost(DoodleStroke stroke, {bool force = false}) {
    final now = DateTime.now();
    if (!force && now.difference(_lastSyncTime).inMilliseconds < 55) return;
    _lastSyncTime = now;
    _dispatch('upsert_stroke', {'stroke': stroke.toJson()});
  }

  void _submitGuess() {
    final txt = _guessCtrl.text.trim();
    if (txt.isEmpty) return;
    _guessCtrl.clear();
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    _dispatch('guess', {'text': txt});
  }

  @override
  Widget build(BuildContext context) {
    final pub = widget.lanSession.publicState;
    final priv = widget.lanSession.privateState;
    final myId = widget.lanSession.localPlayerId;

    final phase = pub['phase']?.toString() ?? 'choose';
    final round = (pub['round'] as num?)?.toInt() ?? 1;
    final maxRounds = (pub['maxRounds'] as num?)?.toInt() ?? 3;
    final artistId = pub['artistId']?.toString() ?? '';
    final artistName = pub['artistName']?.toString() ?? 'Artist';
    final isArtist = myId == artistId;
    final seconds = (pub['secondsLeft'] as num?)?.toInt() ?? 0;
    final masked = pub['maskedWord']?.toString() ?? '';
    final secret = priv['secretWord']?.toString() ?? '';
    final choices = ((priv['choices'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final guessedIds = ((pub['guessedIds'] as List?) ?? const [])
        .map((e) => e.toString())
        .toSet();
    final alreadyGuessed = guessedIds.contains(myId);

    final remoteStrokes = ((pub['strokes'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => DoodleStroke.fromJson(m.cast<String, dynamic>()))
        .toList();
    final displayStrokes = <DoodleStroke>[
      for (final s in remoteStrokes)
        if (!isArtist ||
            _activeLocalStroke == null ||
            s.id != _activeLocalStroke!.id)
          s,
      if (isArtist && _activeLocalStroke != null) _activeLocalStroke!,
    ];

    final chat = ((pub['chat'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => DoodleChatMsg.fromJson(m.cast<String, dynamic>()))
        .toList();

    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      resizeToAvoidBottomInset: true,
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Doodle Rush',
              subtitle: 'Round $round/$maxRounds · $artistName · ${seconds}s',
              accent: widget.game.accent,
              onClose: () => Navigator.of(context).maybePop(),
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle,
                      size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            if (phase == 'end')
              Expanded(
                child: GameEndView(
                  title: 'Doodle Rush Complete!',
                  subtitle: 'Final scores across all $maxRounds rounds.',
                  accent: widget.game.accent,
                  players: _players,
                  canReplay: isHost,
                  onReplay:
                      isHost ? () => widget.lanSession.triggerReplay() : null,
                  onExit: () => Navigator.of(context).maybePop(),
                ),
              )
            else ...[
              // Live Scoreboard Strip
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _players.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final p = _players[i];
                    final drawing = p.id == artistId;
                    final guessed = guessedIds.contains(p.id);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: drawing
                            ? widget.game.accent.withValues(alpha: 0.16)
                            : guessed
                                ? LokalTheme.green.withValues(alpha: 0.14)
                                : card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: drawing
                              ? widget.game.accent
                              : guessed
                                  ? LokalTheme.green
                                  : border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (drawing)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: Icon(CupertinoIcons.pencil,
                                  size: 13, color: widget.game.accent),
                            )
                          else if (guessed)
                            const Padding(
                              padding: EdgeInsets.only(right: 5),
                              child: Icon(CupertinoIcons.checkmark_circle_fill,
                                  size: 13, color: LokalTheme.green),
                            ),
                          Text(
                            p.id == myId ? '${p.name} (You)' : p.name,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${p.score}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: drawing
                                  ? widget.game.accent
                                  : guessed
                                      ? LokalTheme.green
                                      : secondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              if (phase == 'choose')
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: isArtist
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: widget.game.accent
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'YOUR TURN TO DRAW · ROUND $round/$maxRounds',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                      color: widget.game.accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Pick a word to draw (${seconds}s)',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                for (final word in choices) ...[
                                  GlassButton.custom(
                                    onTap: () {
                                      if (widget.prefs.hapticsEnabled) {
                                        HapticFeedback.selectionClick();
                                      }
                                      _dispatch(
                                          'choose_word', {'word': word});
                                    },
                                    width: double.infinity,
                                    height: 52,
                                    shape: LokalTheme.btnShape,
                                    style: GlassButtonStyle.prominent,
                                    tintColor: widget.game.accent,
                                    child: Text(
                                      word,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: CupertinoColors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CupertinoActivityIndicator(radius: 14),
                                const SizedBox(height: 14),
                                Text(
                                  '$artistName is choosing a word…',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Round $round of $maxRounds · Auto-starts in ${seconds}s',
                                  style: TextStyle(
                                      fontSize: 13.5, color: secondary),
                                ),
                              ],
                            ),
                    ),
                  ),
                )
              else ...[
                // Word / Hint / Reveal Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: phase == 'reveal'
                          ? LokalTheme.green.withValues(alpha: 0.14)
                          : card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: phase == 'reveal' ? LokalTheme.green : border,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            phase == 'reveal'
                                ? 'Word: $masked'
                                : (isArtist && secret.isNotEmpty
                                    ? secret
                                    : masked),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing:
                                  (isArtist || phase == 'reveal') ? 0.5 : 2.2,
                              color: phase == 'reveal'
                                  ? LokalTheme.green
                                  : isArtist
                                      ? widget.game.accent
                                      : primary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (seconds <= 15
                                    ? LokalTheme.red
                                    : widget.game.accent)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            phase == 'reveal'
                                ? 'Next ${seconds}s'
                                : '${seconds}s',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: seconds <= 15
                                  ? LokalTheme.red
                                  : widget.game.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Fixed-Aspect-Ratio Drawing Canvas (scales identically across tablets & phones)
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: LayoutBuilder(
                          builder: (_, box) {
                            final w = box.maxWidth;
                            final h = box.maxHeight;
                            Offset normalize(Offset local) => Offset(
                                  (local.dx / w).clamp(0.0, 1.0),
                                  (local.dy / h).clamp(0.0, 1.0),
                                );
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: GestureDetector(
                                onPanStart: isArtist && phase == 'draw'
                                    ? (d) {
                                        final newStroke = DoodleStroke(
                                          id: 's_${++_strokeSeq}_$myId',
                                          colorValue: _brushColor.toARGB32(),
                                          width: _brushWidth,
                                          points: [normalize(d.localPosition)],
                                        );
                                        setState(() {
                                          _activeLocalStroke = newStroke;
                                        });
                                        _sendStrokeToHost(newStroke,
                                            force: true);
                                      }
                                    : null,
                                onPanUpdate: isArtist && phase == 'draw'
                                    ? (d) {
                                        final st = _activeLocalStroke;
                                        if (st == null) return;
                                        final pt = normalize(d.localPosition);
                                        if (st.points.isNotEmpty &&
                                            (pt - st.points.last)
                                                    .distanceSquared <
                                                0.000012) {
                                          return;
                                        }
                                        setState(() {
                                          st.points.add(pt);
                                        });
                                        _sendStrokeToHost(st);
                                      }
                                    : null,
                                onPanEnd: isArtist && phase == 'draw'
                                    ? (_) {
                                        final st = _activeLocalStroke;
                                        if (st == null) return;
                                        _sendStrokeToHost(st, force: true);
                                        setState(
                                            () => _activeLocalStroke = null);
                                      }
                                    : null,
                                child: Container(
                                  width: w,
                                  height: h,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1C1C1E),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: border),
                                  ),
                                  child: CustomPaint(
                                    painter: _DoodlePainter(displayStrokes),
                                    size: Size(w, h),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // Artist Brush Controls
                if (isArtist && phase == 'draw')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _palette.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final col = _palette[i];
                              final selected =
                                  _brushColor.toARGB32() == col.toARGB32();
                              return GestureDetector(
                                onTap: () => setState(() => _brushColor = col),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: col,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          selected ? LokalTheme.blue : border,
                                      width: selected ? 3 : 1.2,
                                    ),
                                  ),
                                  child: i == _palette.length - 1
                                      ? const Icon(CupertinoIcons.bandage,
                                          size: 14,
                                          color: CupertinoColors.white)
                                      : null,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final size in [3.0, 5.5, 10.5]) ...[
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                color: _brushWidth == size
                                    ? widget.game.accent
                                        .withValues(alpha: 0.22)
                                    : card,
                                borderRadius: BorderRadius.circular(10),
                                onPressed: () =>
                                    setState(() => _brushWidth = size),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: size + 3,
                                      height: size + 3,
                                      decoration: BoxDecoration(
                                        color: primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      size == 3.0
                                          ? 'Thin'
                                          : size == 5.5
                                              ? 'Med'
                                              : 'Thick',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            const Spacer(),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              color: card,
                              borderRadius: BorderRadius.circular(10),
                              onPressed: () {
                                if (widget.prefs.hapticsEnabled) {
                                  HapticFeedback.selectionClick();
                                }
                                _dispatch('undo', {});
                              },
                              child: Icon(CupertinoIcons.arrow_uturn_left,
                                  size: 16, color: primary),
                            ),
                            const SizedBox(width: 6),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              color: LokalTheme.red.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                              onPressed: () => _dispatch('clear', {}),
                              child: const Icon(CupertinoIcons.trash,
                                  size: 16, color: LokalTheme.red),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                // Chat / Guess Feed
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                      ),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(10),
                        itemCount: chat.length,
                        itemBuilder: (_, i) {
                          final msg = chat[i];
                          final color = switch (msg.kind) {
                            'correct' => LokalTheme.green,
                            'close' => LokalTheme.orange,
                            'system' => widget.game.accent,
                            _ => primary,
                          };
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              msg.kind == 'guess' || msg.kind == 'close'
                                  ? '${msg.sender}: ${msg.text}'
                                  : msg.text,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: msg.kind == 'guess'
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                                color: color,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                if (!isArtist && phase == 'draw')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoTextField(
                            controller: _guessCtrl,
                            enabled: !alreadyGuessed,
                            placeholder: alreadyGuessed
                                ? 'Guessed! Waiting for others…'
                                : 'Type your guess…',
                            placeholderStyle: TextStyle(color: secondary),
                            style: TextStyle(color: primary, fontSize: 14),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: border),
                            ),
                            onSubmitted: (_) => _submitGuess(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassButton.custom(
                          enabled: !alreadyGuessed,
                          onTap: alreadyGuessed ? () {} : _submitGuess,
                          height: 44,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: widget.game.accent,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14),
                            child: Icon(CupertinoIcons.arrow_up_circle_fill,
                                size: 20, color: CupertinoColors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  final List<DoodleStroke> strokes;
  const _DoodlePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final widthScale = size.width / 360.0;
    for (final st in strokes) {
      if (st.points.isEmpty) continue;
      final scaledWidth = (st.width * widthScale).clamp(1.5, 28.0);
      final paint = Paint()
        ..color = Color(st.colorValue)
        ..strokeWidth = scaledWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (st.points.length == 1) {
        final p = Offset(
          st.points.first.dx * size.width,
          st.points.first.dy * size.height,
        );
        canvas.drawCircle(
            p, scaledWidth / 2, paint..style = PaintingStyle.fill);
        continue;
      }

      final path = Path();
      final p0 = Offset(
        st.points.first.dx * size.width,
        st.points.first.dy * size.height,
      );
      path.moveTo(p0.dx, p0.dy);

      for (var i = 1; i < st.points.length - 1; i++) {
        final p1 = Offset(
          st.points[i].dx * size.width,
          st.points[i].dy * size.height,
        );
        final p2 = Offset(
          st.points[i + 1].dx * size.width,
          st.points[i + 1].dy * size.height,
        );
        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
        path.quadraticBezierTo(p1.dx, p1.dy, mid.dx, mid.dy);
      }

      final last = Offset(
        st.points.last.dx * size.width,
        st.points.last.dy * size.height,
      );
      path.lineTo(last.dx, last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DoodlePainter old) => true;
}
