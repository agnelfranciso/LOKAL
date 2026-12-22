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

class _RelayPiece {
  final String authorId;
  final String authorName;
  final int colorIndex;
  final String shownCutoff;
  final String addedText;

  const _RelayPiece({
    required this.authorId,
    required this.authorName,
    required this.colorIndex,
    required this.shownCutoff,
    required this.addedText,
  });

  Map<String, dynamic> toJson() => {
        'aid': authorId,
        'an': authorName,
        'ci': colorIndex,
        'sc': shownCutoff,
        'at': addedText,
      };

  static _RelayPiece fromJson(Map<String, dynamic> m) => _RelayPiece(
        authorId: m['aid']?.toString() ?? '',
        authorName: m['an']?.toString() ?? '',
        colorIndex: (m['ci'] as num?)?.toInt() ?? 0,
        shownCutoff: m['sc']?.toString() ?? '',
        addedText: m['at']?.toString() ?? '',
      );
}

class CutAndContinueGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const CutAndContinueGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<CutAndContinueGameScreen> createState() =>
      _CutAndContinueGameScreenState();
}

class _CutAndContinueGameScreenState extends State<CutAndContinueGameScreen> {
  static const _starterIdeas = <String>[
    'I walked into the kitchen at 3 AM and saw',
    'The principal got on the intercom and announced that',
    'My Uber driver suddenly turned off the highway because',
    'The fortune cookie I opened didn’t have a fortune, it said',
    'We thought the Airbnb was normal until we opened the closet and',
    'Instead of a birthday cake, everyone brought',
    'The group chat went completely silent the moment someone sent',
    'I tried to act cool during the job interview, right before I',
  ];

  final _rng = Random();
  final _textCtrl = TextEditingController();
  late List<Player> _players;

  // Host state
  String _phase = 'write'; // write | continue | reveal
  int _step = 0;
  int _totalSteps = 3;
  int _secondsLeft = 35;
  Timer? _timer;
  late List<List<_RelayPiece>> _chains;
  final Map<String, _RelayPiece> _submissions = {};
  int _revealChainIdx = 0;

  // Local UI state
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
      }
    });
  }

  void _onReplay() {
    if (isHost) _startMatch();
  }

  void _startMatch() {
    _totalSteps = _players.length.clamp(3, 5);
    _chains = List.generate(_players.length, (_) => []);
    _revealChainIdx = 0;
    _startStep(0);
  }

  void _startStep(int step) {
    _timer?.cancel();
    _step = step;
    _phase = step == 0 ? 'write' : 'continue';
    _secondsLeft = step == 0 ? 35 : 30;
    _submissions.clear();
    _submittedLocal = false;
    _textCtrl.clear();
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

  /// Cuts off a sentence at a natural cliffhanger point so the next player
  /// only sees the trailing hook (never the full beginning).
  String _smartCutoff(String raw) {
    final clean = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    final words = clean.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.length <= 3) return '… $clean';

    // Prefer cutting right after a comma or conjunction in the middle half
    const hooks = {'and', 'but', 'because', 'when', 'until', 'then', 'so', 'while'};
    final minIdx = (words.length * 0.35).floor().clamp(1, words.length - 2);
    final maxIdx = (words.length * 0.72).ceil().clamp(minIdx, words.length - 1);

    for (var i = maxIdx - 1; i >= minIdx; i--) {
      final w = words[i].toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
      if (words[i].endsWith(',') || hooks.contains(w)) {
        final tail = words.sublist(i).join(' ');
        return '… $tail';
      }
    }

    // Default: keep the last 4 words (or 3 for shorter lines)
    final keep = words.length >= 7 ? 4 : 3;
    return '… ${words.sublist(words.length - keep).join(' ')}';
  }

  void _finalizeStep() {
    _timer?.cancel();
    for (var i = 0; i < _players.length; i++) {
      final p = _players[i];
      final chainIdx = _chainForPlayerIndex(i, _step);
      final sub = _submissions[p.id];
      if (sub != null) {
        _chains[chainIdx].add(sub);
      } else {
        final prevCutoff = _step == 0 || _chains[chainIdx].isEmpty
            ? ''
            : _smartCutoff(_chains[chainIdx].last.addedText);
        _chains[chainIdx].add(_RelayPiece(
          authorId: p.id,
          authorName: p.name,
          colorIndex: p.colorIndex,
          shownCutoff: prevCutoff,
          addedText: _step == 0
              ? _starterIdeas[_rng.nextInt(_starterIdeas.length)]
              : 'and nobody ever spoke of it again.',
        ));
      }
    }

    if (_step + 1 < _totalSteps) {
      _startStep(_step + 1);
    } else {
      _phase = 'reveal';
      _revealChainIdx = 0;
      _sync();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (_phase == 'reveal') {
      if (pid != widget.lanSession.hostPlayerId) return;
      if (action == 'next_chain' && _revealChainIdx + 1 < _chains.length) {
        _revealChainIdx++;
        _sync();
      } else if (action == 'prev_chain' && _revealChainIdx > 0) {
        _revealChainIdx--;
        _sync();
      }
      return;
    }

    if (action == 'submit' && !_submissions.containsKey(pid)) {
      final txt = (payload['text']?.toString() ?? '').trim();
      if (txt.isEmpty) return;
      final pIdx = _players.indexWhere((p) => p.id == pid);
      if (pIdx < 0) return;
      final sender = _players[pIdx];
      final chainIdx = _chainForPlayerIndex(pIdx, _step);
      final cutoff = _step == 0 || _chains[chainIdx].isEmpty
          ? ''
          : _smartCutoff(_chains[chainIdx].last.addedText);

      _submissions[pid] = _RelayPiece(
        authorId: pid,
        authorName: sender.name,
        colorIndex: sender.colorIndex,
        shownCutoff: cutoff,
        addedText: txt,
      );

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
      pub['revealChainIdx'] = _revealChainIdx;
      pub['totalChains'] = _chains.length;
      pub['revealPieces'] =
          _chains[_revealChainIdx].map((e) => e.toJson()).toList();
    }

    final priv = <String, Map<String, dynamic>>{};
    for (var i = 0; i < _players.length; i++) {
      final p = _players[i];
      if (_phase == 'continue') {
        final chainIdx = _chainForPlayerIndex(i, _step);
        final prev = _chains[chainIdx].isNotEmpty
            ? _chains[chainIdx].last.addedText
            : '';
        priv[p.id] = {'cutoff': _smartCutoff(prev)};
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

  void _submitText() {
    final txt = _textCtrl.text.trim();
    if (txt.isEmpty || _submittedLocal) return;
    setState(() => _submittedLocal = true);
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    _dispatch('submit', {'text': txt});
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
    final cutoff = priv['cutoff']?.toString() ?? '';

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
              title: 'Cut & Continue',
              subtitle: phase == 'reveal'
                  ? 'Story Reveal'
                  : 'Turn ${step + 1}/$totalSteps · ${seconds}s · ${submittedIds.length}/${_players.length} done',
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
                        'Sent! Waiting for others…',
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
            else
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      phase == 'write'
                          ? 'Write an Opening Sentence!'
                          : 'Continue the Cliffhanger!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      phase == 'write'
                          ? 'We’ll cut off the start and pass only the tail hook to the next player.'
                          : 'You only see the cut-off ending from the previous player—add your twist!',
                      style: TextStyle(fontSize: 13.5, color: secondary),
                    ),
                    if (phase == 'continue' && cutoff.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: widget.game.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: widget.game.accent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CUT-OFF SNIPPET',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: widget.game.accent,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              cutoff,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    CupertinoTextField(
                      controller: _textCtrl,
                      maxLines: 3,
                      placeholder: phase == 'write'
                          ? 'e.g. I walked into the kitchen at 3 AM and saw…'
                          : 'Finish or twist that thought…',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(color: primary, fontSize: 15),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                      ),
                    ),
                    if (phase == 'write') ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          color: card,
                          borderRadius: BorderRadius.circular(99),
                          onPressed: () {
                            _textCtrl.text =
                                _starterIdeas[_rng.nextInt(_starterIdeas.length)];
                          },
                          child: Text(
                            'Random Starter',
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
                        phase == 'write'
                            ? 'Send Opening Line'
                            : 'Add & Pass On',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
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
    final pieces = ((pub['revealPieces'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => _RelayPiece.fromJson(m.cast<String, dynamic>()))
        .toList();
    final starterName = pieces.isNotEmpty ? pieces.first.authorName : 'Player';
    final finalSentence = pieces.map((e) => e.addedText.trim()).join(' ');
    final isLast = chainIdx + 1 >= totalChains;

    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$starterName’s Sentence (${chainIdx + 1}/$totalChains)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
                Text(
                  '${pieces.length} writers',
                  style: TextStyle(fontSize: 13, color: secondary),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                // What it finally became
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.game.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: widget.game.accent),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WHAT IT FINALLY BECAME',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: widget.game.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"$finalSentence"',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'WHO WROTE EACH PART',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: secondary,
                  ),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < pieces.length; i++) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Player(
                                  id: pieces[i].authorId,
                                  name: pieces[i].authorName,
                                  colorIndex: pieces[i].colorIndex,
                                ).color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              i == 0
                                  ? '${pieces[i].authorName} started:'
                                  : '${pieces[i].authorName} saw "${pieces[i].shownCutoff}" & added:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pieces[i].addedText,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isHost)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: isLast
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
                      onTap: () => _dispatch('next_chain', {}),
                      width: double.infinity,
                      height: 48,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: widget.game.accent,
                      child: const Text(
                        'Next Story →',
                        style: TextStyle(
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
