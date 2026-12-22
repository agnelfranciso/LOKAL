import 'dart:async';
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
import 'doodle_rush_game.dart';

class _ChainEntry {
  final String kind; // 'text' | 'draw'
  final String authorId;
  final String authorName;
  final String text;
  final List<DoodleStroke> strokes;

  const _ChainEntry({
    required this.kind,
    required this.authorId,
    required this.authorName,
    this.text = '',
    this.strokes = const [],
  });

  Map<String, dynamic> toJson() => {
        'k': kind,
        'aid': authorId,
        'an': authorName,
        't': text,
        if (strokes.isNotEmpty) 's': strokes.map((e) => e.toJson()).toList(),
      };

  static _ChainEntry fromJson(Map<String, dynamic> m) => _ChainEntry(
        kind: m['k']?.toString() ?? 'text',
        authorId: m['aid']?.toString() ?? '',
        authorName: m['an']?.toString() ?? '',
        text: m['t']?.toString() ?? '',
        strokes: ((m['s'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => DoodleStroke.fromJson(e.cast<String, dynamic>()))
            .toList(),
      );
}

class SketchChainGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const SketchChainGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<SketchChainGameScreen> createState() => _SketchChainGameScreenState();
}

class _SketchChainGameScreenState extends State<SketchChainGameScreen> {
  static const _palette = <Color>[
    CupertinoColors.white,
    Color(0xFFFF3B30),
    Color(0xFFFF9500),
    Color(0xFFFFCC00),
    Color(0xFF30D158),
    Color(0xFF0A84FF),
    Color(0xFFBF5AF2),
    Color(0xFF1C1C1E),
  ];

  static const _starterIdeas = <String>[
    'A penguin robbing a grocery store',
    'Grandma winning a breakdance battle',
    'Aliens abducting a confused pizza guy',
    'A cat running for mayor',
    'A dinosaur trying to use a smartphone',
    'Pirates arguing over a parking spot',
    'A wizard whose wand only makes toast',
    'A sleepy astronaut brushing teeth in space',
    'A dog driving a tiny sports car',
    'Two ghosts fighting over the last Wi-Fi bar',
  ];

  final _rng = Random();
  final _textCtrl = TextEditingController();
  late List<Player> _players;

  // Host state
  String _phase = 'write'; // write | draw | guess | reveal
  int _step = 0;
  int _totalSteps = 3;
  int _secondsLeft = 40;
  Timer? _timer;
  late List<List<_ChainEntry>> _chains;
  final Map<String, _ChainEntry> _submissions = {};
  int _revealChainIdx = 0;
  int _revealEntryCount = 1;

  // Local drawing state
  Color _brushColor = CupertinoColors.white;
  double _brushWidth = 5.0;
  int _strokeSeq = 0;
  final List<DoodleStroke> _localStrokes = [];
  DoodleStroke? _activeStroke;
  bool _submittedLocal = false;
  int _lastSeenStep = -1;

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
    _textCtrl.dispose();
    widget.lanSession.removeListener(_onLan);
    if (widget.lanSession.onGameReplayed == _onReplay) {
      widget.lanSession.onGameReplayed = null;
    }
    super.dispose();
  }

  void _onLan() {
    if (!mounted || isHost) return;
    final pub = widget.lanSession.publicState;
    final step = (pub['step'] as num?)?.toInt() ?? 0;
    setState(() {
      _players = widget.lanSession.players;
      if (step != _lastSeenStep) {
        _lastSeenStep = step;
        _submittedLocal = false;
        _textCtrl.clear();
        _localStrokes.clear();
        _activeStroke = null;
      }
    });
  }

  void _onReplay() {
    if (isHost) _startMatch();
  }

  void _startMatch() {
    _totalSteps = _players.length.clamp(3, 6);
    _chains = List.generate(_players.length, (_) => []);
    _step = 0;
    _revealChainIdx = 0;
    _revealEntryCount = 1;
    _startStep(0);
  }

  void _startStep(int step) {
    _timer?.cancel();
    _step = step;
    _submissions.clear();
    _submittedLocal = false;
    _textCtrl.clear();
    _localStrokes.clear();
    _activeStroke = null;

    if (step == 0) {
      _phase = 'write';
      _secondsLeft = 40;
    } else if (step.isOdd) {
      _phase = 'draw';
      _secondsLeft = 50;
    } else {
      _phase = 'guess';
      _secondsLeft = 30;
    }
    _sync();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase == 'reveal') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        _sync();
      } else {
        _finalizeStep();
      }
    });
  }

  int _chainForPlayerIndex(int pIdx, int step) {
    final n = _players.length;
    return ((pIdx - step) % n + n) % n;
  }

  void _finalizeStep() {
    _timer?.cancel();
    for (var i = 0; i < _players.length; i++) {
      final p = _players[i];
      final chainIdx = _chainForPlayerIndex(i, _step);
      final entry = _submissions[p.id];
      if (entry != null) {
        _chains[chainIdx].add(entry);
      } else if (_phase == 'draw') {
        _chains[chainIdx].add(_ChainEntry(
          kind: 'draw',
          authorId: p.id,
          authorName: p.name,
          strokes: const [],
        ));
      } else {
        _chains[chainIdx].add(_ChainEntry(
          kind: 'text',
          authorId: p.id,
          authorName: p.name,
          text: _phase == 'write'
              ? _starterIdeas[_rng.nextInt(_starterIdeas.length)]
              : '(No guess)',
        ));
      }
    }

    if (_step + 1 < _totalSteps) {
      _startStep(_step + 1);
    } else {
      _phase = 'reveal';
      _revealChainIdx = 0;
      _revealEntryCount = 1;
      _sync();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (_phase == 'reveal') {
      if (pid != widget.lanSession.hostPlayerId) return;
      if (action == 'reveal_next') {
        final chain = _chains[_revealChainIdx];
        if (_revealEntryCount < chain.length) {
          _revealEntryCount++;
        } else if (_revealChainIdx + 1 < _chains.length) {
          _revealChainIdx++;
          _revealEntryCount = 1;
        }
        _sync();
      }
      return;
    }

    if (action == 'submit' && !_submissions.containsKey(pid)) {
      final sender = _players.firstWhere(
        (p) => p.id == pid,
        orElse: () => _players.first,
      );
      if (_phase == 'draw') {
        final rawStrokes = ((payload['strokes'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => DoodleStroke.fromJson(m.cast<String, dynamic>()))
            .toList();
        _submissions[pid] = _ChainEntry(
          kind: 'draw',
          authorId: pid,
          authorName: sender.name,
          strokes: rawStrokes,
        );
      } else {
        final txt = (payload['text']?.toString() ?? '').trim();
        if (txt.isEmpty) return;
        _submissions[pid] = _ChainEntry(
          kind: 'text',
          authorId: pid,
          authorName: sender.name,
          text: txt,
        );
      }

      if (_submissions.length >= _players.length) {
        _finalizeStep();
      } else {
        _sync();
      }
    }
  }

  void _sync() {
    final pub = <String, dynamic>{
      'phase': _phase,
      'step': _step,
      'totalSteps': _totalSteps,
      'secondsLeft': _secondsLeft,
      'submittedIds': _submissions.keys.toList(),
    };
    if (_phase == 'reveal') {
      final chain = _chains[_revealChainIdx];
      pub['revealChainIdx'] = _revealChainIdx;
      pub['totalChains'] = _chains.length;
      pub['revealOwner'] = _players[_revealChainIdx].name;
      pub['revealEntryCount'] = _revealEntryCount;
      pub['revealTotalEntries'] = chain.length;
      pub['revealEntries'] =
          chain.take(_revealEntryCount).map((e) => e.toJson()).toList();
    }

    final priv = <String, Map<String, dynamic>>{};
    for (var i = 0; i < _players.length; i++) {
      final p = _players[i];
      if (_phase == 'write' || _phase == 'reveal') {
        priv[p.id] = {};
      } else {
        final chainIdx = _chainForPlayerIndex(i, _step);
        final prev = _chains[chainIdx].isNotEmpty
            ? _chains[chainIdx].last
            : const _ChainEntry(kind: 'text', authorId: '', authorName: '');
        priv[p.id] = {'prompt': prev.toJson()};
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

  void _submitText() {
    final txt = _textCtrl.text.trim();
    if (txt.isEmpty || _submittedLocal) return;
    setState(() => _submittedLocal = true);
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    _dispatch('submit', {'text': txt});
  }

  void _submitDrawing() {
    if (_submittedLocal) return;
    setState(() => _submittedLocal = true);
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    _dispatch('submit', {
      'strokes': _localStrokes.map((s) => s.toJson()).toList(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final pub = widget.lanSession.publicState;
    final priv = widget.lanSession.privateState;
    final myId = widget.lanSession.localPlayerId;

    final phase = pub['phase']?.toString() ?? 'write';
    final step = (pub['step'] as num?)?.toInt() ?? 0;
    final totalSteps = (pub['totalSteps'] as num?)?.toInt() ?? 3;
    final seconds = (pub['secondsLeft'] as num?)?.toInt() ?? 0;
    final submittedIds = ((pub['submittedIds'] as List?) ?? const [])
        .map((e) => e.toString())
        .toSet();
    final isSubmitted = _submittedLocal || submittedIds.contains(myId);

    final promptMap = (priv['prompt'] as Map?)?.cast<String, dynamic>();
    final promptEntry =
        promptMap != null ? _ChainEntry.fromJson(promptMap) : null;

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
              title: 'Sketch Chain',
              subtitle: phase == 'reveal'
                  ? 'Chain Reveal'
                  : 'Step ${step + 1}/$totalSteps · ${seconds}s · ${submittedIds.length}/${_players.length} done',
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
            if (phase == 'reveal')
              _buildRevealView(pub, primary, secondary, card, border)
            else if (isSubmitted)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CupertinoActivityIndicator(radius: 14),
                      const SizedBox(height: 14),
                      Text(
                        'Locked in! Waiting for others…',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${submittedIds.length} / ${_players.length} ready · ${seconds}s left',
                        style: TextStyle(fontSize: 13.5, color: secondary),
                      ),
                    ],
                  ),
                ),
              )
            else if (phase == 'draw')
              _buildDrawView(promptEntry, primary, secondary, card, border)
            else
              _buildTextView(phase, promptEntry, primary, secondary, card, border),
          ],
        ),
      ),
    );
  }

  Widget _buildTextView(
    String phase,
    _ChainEntry? promptEntry,
    Color primary,
    Color secondary,
    Color card,
    Color border,
  ) {
    final isWrite = phase == 'write';
    return Expanded(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            isWrite ? 'Start a Wild Sentence!' : 'What is this drawing?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isWrite
                ? 'Someone else will have to draw whatever you write.'
                : 'Describe what you see in one sentence.',
            style: TextStyle(fontSize: 13.5, color: secondary),
          ),
          const SizedBox(height: 16),
          if (!isWrite && promptEntry != null) ...[
            Center(
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C1E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: border),
                  ),
                  child: CustomPaint(
                    painter: _ChainPainter(promptEntry.strokes),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          CupertinoTextField(
            controller: _textCtrl,
            maxLines: isWrite ? 2 : 1,
            placeholder: isWrite
                ? 'e.g. A penguin robbing a grocery store'
                : 'Type what you think this drawing is…',
            placeholderStyle: TextStyle(color: secondary),
            style: TextStyle(color: primary, fontSize: 15),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            onSubmitted: (_) => _submitText(),
          ),
          if (isWrite) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: CupertinoButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: card,
                borderRadius: BorderRadius.circular(99),
                onPressed: () {
                  _textCtrl.text =
                      _starterIdeas[_rng.nextInt(_starterIdeas.length)];
                },
                child: Text(
                  'Random Idea',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: widget.game.accent,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          GlassButton.custom(
            onTap: _submitText,
            width: double.infinity,
            height: 50,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              isWrite ? 'Send Sentence' : 'Submit Guess',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawView(
    _ChainEntry? promptEntry,
    Color primary,
    Color secondary,
    Color card,
    Color border,
  ) {
    final display = <DoodleStroke>[
      ..._localStrokes,
      if (_activeStroke != null) _activeStroke!,
    ];
    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: widget.game.accent.withValues(alpha: 0.5)),
              ),
              child: Text(
                'Draw: "${promptEntry?.text ?? ''}"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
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
                          onPanStart: (d) {
                            setState(() {
                              _activeStroke = DoodleStroke(
                                id: 'sc_${++_strokeSeq}',
                                colorValue: _brushColor.toARGB32(),
                                width: _brushWidth,
                                points: [normalize(d.localPosition)],
                              );
                            });
                          },
                          onPanUpdate: (d) {
                            final st = _activeStroke;
                            if (st == null) return;
                            final pt = normalize(d.localPosition);
                            if (st.points.isNotEmpty &&
                                (pt - st.points.last).distanceSquared <
                                    0.000012) {
                              return;
                            }
                            setState(() => st.points.add(pt));
                          },
                          onPanEnd: (_) {
                            final st = _activeStroke;
                            if (st == null) return;
                            setState(() {
                              _localStrokes.add(st);
                              _activeStroke = null;
                            });
                          },
                          child: Container(
                            width: w,
                            height: h,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1C1C1E),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: border),
                            ),
                            child: CustomPaint(
                              painter: _ChainPainter(display),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              children: [
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _palette.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final col = _palette[i];
                      final selected = _brushColor.toARGB32() == col.toARGB32();
                      return GestureDetector(
                        onTap: () => setState(() => _brushColor = col),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: col,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? LokalTheme.blue : border,
                              width: selected ? 3 : 1.2,
                            ),
                          ),
                          child: i == _palette.length - 1
                              ? const Icon(CupertinoIcons.bandage,
                                  size: 14, color: CupertinoColors.white)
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
                            horizontal: 10, vertical: 6),
                        color: _brushWidth == size
                            ? widget.game.accent.withValues(alpha: 0.22)
                            : card,
                        borderRadius: BorderRadius.circular(10),
                        onPressed: () => setState(() => _brushWidth = size),
                        child: Text(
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
                      ),
                      const SizedBox(width: 6),
                    ],
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      color: card,
                      borderRadius: BorderRadius.circular(10),
                      onPressed: () {
                        if (_localStrokes.isNotEmpty) {
                          setState(() => _localStrokes.removeLast());
                        }
                      },
                      child: Icon(CupertinoIcons.arrow_uturn_left,
                          size: 16, color: primary),
                    ),
                    const SizedBox(width: 6),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      color: LokalTheme.red.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      onPressed: () => setState(() => _localStrokes.clear()),
                      child: const Icon(CupertinoIcons.trash,
                          size: 16, color: LokalTheme.red),
                    ),
                    const Spacer(),
                    GlassButton.custom(
                      onTap: _submitDrawing,
                      height: 38,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: widget.game.accent,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'Done!',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: CupertinoColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealView(
    Map<String, dynamic> pub,
    Color primary,
    Color secondary,
    Color card,
    Color border,
  ) {
    final chainIdx = (pub['revealChainIdx'] as num?)?.toInt() ?? 0;
    final totalChains = (pub['totalChains'] as num?)?.toInt() ?? 1;
    final owner = pub['revealOwner']?.toString() ?? 'Player';
    final count = (pub['revealEntryCount'] as num?)?.toInt() ?? 1;
    final total = (pub['revealTotalEntries'] as num?)?.toInt() ?? 1;
    final entries = ((pub['revealEntries'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => _ChainEntry.fromJson(m.cast<String, dynamic>()))
        .toList();
    final isLastEverything =
        chainIdx + 1 >= totalChains && count >= total;

    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$owner’s Chain (${chainIdx + 1}/$totalChains)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
                Text(
                  'Step $count/$total',
                  style: TextStyle(fontSize: 13, color: secondary),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final e = entries[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.kind == 'draw'
                            ? '${e.authorName} drew:'
                            : (i == 0
                                ? '${e.authorName} started with:'
                                : '${e.authorName} guessed:'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: widget.game.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (e.kind == 'draw')
                        AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1C1C1E),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: CustomPaint(
                              painter: _ChainPainter(e.strokes),
                            ),
                          ),
                        )
                      else
                        Text(
                          '"${e.text}"',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (isHost)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: isLastEverything
                  ? Row(
                      children: [
                        Expanded(
                          child: GlassButton.custom(
                            onTap: () => widget.lanSession.triggerReplay(),
                            height: 48,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: widget.game.accent,
                            child: const Text(
                              'Play Again',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: CupertinoColors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassButton.custom(
                            onTap: () => Navigator.of(context).maybePop(),
                            height: 48,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.filled,
                            tintColor: LokalTheme.blue,
                            child: const Text(
                              'Exit',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: LokalTheme.blue,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : GlassButton.custom(
                      onTap: () => _dispatch('reveal_next', {}),
                      width: double.infinity,
                      height: 48,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: widget.game.accent,
                      child: Text(
                        count < total ? 'Reveal Next Step' : 'Next Chain →',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _ChainPainter extends CustomPainter {
  final List<DoodleStroke> strokes;
  const _ChainPainter(this.strokes);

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
      path.moveTo(
        st.points.first.dx * size.width,
        st.points.first.dy * size.height,
      );
      for (var i = 1; i < st.points.length - 1; i++) {
        final p1 = Offset(
          st.points[i].dx * size.width,
          st.points[i].dy * size.height,
        );
        final p2 = Offset(
          st.points[i + 1].dx * size.width,
          st.points[i + 1].dy * size.height,
        );
        path.quadraticBezierTo(
          p1.dx,
          p1.dy,
          (p1.dx + p2.dx) / 2,
          (p1.dy + p2.dy) / 2,
        );
      }
      path.lineTo(
        st.points.last.dx * size.width,
        st.points.last.dy * size.height,
      );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChainPainter old) => true;
}
