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

enum OnuColor { red, yellow, green, blue, wild }

class OnuCard {
  final String id;
  final OnuColor color;
  final String value; // '0'..'9', 'skip', 'reverse', 'draw2', 'wild', 'wild4'

  const OnuCard({
    required this.id,
    required this.color,
    required this.value,
  });

  bool get isWild => color == OnuColor.wild;

  int get points {
    if (value == 'wild' || value == 'wild4') return 50;
    if (value == 'skip' || value == 'reverse' || value == 'draw2') return 20;
    return int.tryParse(value) ?? 0;
  }

  String get shortLabel => switch (value) {
        'skip' => '⊘',
        'reverse' => '⇄',
        'draw2' => '+2',
        'wild' => 'W',
        'wild4' => '+4',
        _ => value,
      };

  String get fullLabel => switch (value) {
        'skip' => 'Skip',
        'reverse' => 'Reverse',
        'draw2' => 'Draw Two',
        'wild' => 'Wild',
        'wild4' => 'Wild +4',
        _ => value,
      };

  bool canPlayOn(OnuCard topCard, OnuColor activeColor) {
    if (isWild) return true;
    if (color == activeColor) return true;
    if (value == topCard.value) return true;
    return false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'c': color.name,
        'v': value,
      };

  static OnuCard fromJson(Map<String, dynamic> m) => OnuCard(
        id: m['id']?.toString() ?? '',
        color: OnuColor.values.firstWhere(
          (e) => e.name == m['c']?.toString(),
          orElse: () => OnuColor.red,
        ),
        value: m['v']?.toString() ?? '0',
      );
}

Color onuColorValue(OnuColor c) => switch (c) {
      OnuColor.red => const Color(0xFFFF3B30),
      OnuColor.yellow => const Color(0xFFFFCC00),
      OnuColor.green => const Color(0xFF30D158),
      OnuColor.blue => const Color(0xFF0A84FF),
      OnuColor.wild => const Color(0xFF2C2C34),
    };

String onuColorName(OnuColor c) => switch (c) {
      OnuColor.red => 'Red',
      OnuColor.yellow => 'Yellow',
      OnuColor.green => 'Green',
      OnuColor.blue => 'Blue',
      OnuColor.wild => 'Wild',
    };

class OnuGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const OnuGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<OnuGameScreen> createState() => _OnuGameScreenState();
}

class _OnuGameScreenState extends State<OnuGameScreen> {
  final _rng = Random();
  late List<Player> _players;

  // Host authoritative state
  List<OnuCard> _drawPile = [];
  List<OnuCard> _discardPile = [];
  final Map<String, List<OnuCard>> _hands = {};
  final Map<String, bool> _onuSafe = {};
  int _turnIdx = 0;
  int _direction = 1; // 1 clockwise, -1 counter-clockwise
  OnuColor _activeColor = OnuColor.red;
  String? _drawnPlayableCardId;
  String _statusBanner = 'Match color or number!';
  String _phase = 'play'; // play, end
  String? _winnerId;
  int _roundPoints = 0;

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
      _startNewMatch(resetScores: true);
    }
  }

  @override
  void dispose() {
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
    if (isHost) _startNewMatch(resetScores: false);
  }

  List<OnuCard> _buildDeck() {
    final deck = <OnuCard>[];
    var seq = 0;
    for (final color in [
      OnuColor.red,
      OnuColor.yellow,
      OnuColor.green,
      OnuColor.blue,
    ]) {
      deck.add(OnuCard(id: 'c_${seq++}', color: color, value: '0'));
      for (var n = 1; n <= 9; n++) {
        deck.add(OnuCard(id: 'c_${seq++}', color: color, value: '$n'));
        deck.add(OnuCard(id: 'c_${seq++}', color: color, value: '$n'));
      }
      for (final action in ['skip', 'reverse', 'draw2']) {
        deck.add(OnuCard(id: 'c_${seq++}', color: color, value: action));
        deck.add(OnuCard(id: 'c_${seq++}', color: color, value: action));
      }
    }
    for (var i = 0; i < 4; i++) {
      deck.add(OnuCard(id: 'c_${seq++}', color: OnuColor.wild, value: 'wild'));
      deck.add(OnuCard(id: 'c_${seq++}', color: OnuColor.wild, value: 'wild4'));
    }
    deck.shuffle(_rng);
    return deck;
  }

  OnuCard? _popDeckCard() {
    if (_drawPile.isEmpty) {
      if (_discardPile.length <= 1) return null;
      final top = _discardPile.removeLast();
      _drawPile = List<OnuCard>.from(_discardPile)..shuffle(_rng);
      _discardPile = [top];
    }
    return _drawPile.removeLast();
  }

  void _startNewMatch({required bool resetScores}) {
    if (resetScores) {
      for (final p in _players) {
        p.score = 0;
      }
    }
    _drawPile = _buildDeck();
    _discardPile = [];
    _hands.clear();
    _onuSafe.clear();
    _direction = 1;
    _turnIdx = 0;
    _drawnPlayableCardId = null;
    _phase = 'play';
    _winnerId = null;
    _roundPoints = 0;

    for (final p in _players) {
      final hand = <OnuCard>[];
      for (var i = 0; i < 7; i++) {
        final c = _popDeckCard();
        if (c != null) hand.add(c);
      }
      _hands[p.id] = hand;
      _onuSafe[p.id] = false;
    }

    // Standard UNO: first discard cannot be Wild Draw Four.
    OnuCard starter = _popDeckCard()!;
    while (starter.value == 'wild4') {
      _drawPile.insert(0, starter);
      _drawPile.shuffle(_rng);
      starter = _popDeckCard()!;
    }
    _discardPile.add(starter);
    _activeColor = starter.isWild
        ? [OnuColor.red, OnuColor.yellow, OnuColor.green, OnuColor.blue][
            _rng.nextInt(4)]
        : starter.color;

    if (starter.value == 'skip') {
      _turnIdx = _stepIndex(_turnIdx, 1);
      _statusBanner = 'Starter Skip! ${_players[_turnIdx].name} starts.';
    } else if (starter.value == 'reverse') {
      if (_players.length == 2) {
        _turnIdx = _stepIndex(_turnIdx, 1);
      } else {
        _direction = -1;
        _turnIdx = _stepIndex(0, 1);
      }
      _statusBanner = 'Starter Reverse! ${_players[_turnIdx].name} starts.';
    } else if (starter.value == 'draw2') {
      final first = _players[0];
      _giveCards(first.id, 2);
      _turnIdx = _stepIndex(0, 1);
      _statusBanner = '${first.name} drew 2 on starter +2!';
    } else {
      _statusBanner = '${_players[_turnIdx].name} goes first!';
    }

    _sync();
  }

  int _stepIndex(int from, int steps) {
    final len = _players.length;
    if (len == 0) return 0;
    return ((from + steps * _direction) % len + len) % len;
  }

  void _giveCards(String pid, int count) {
    final hand = _hands.putIfAbsent(pid, () => []);
    for (var i = 0; i < count; i++) {
      final c = _popDeckCard();
      if (c != null) hand.add(c);
    }
    if (hand.length > 1) _onuSafe[pid] = false;
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (_phase != 'play') return;
    if (action == 'call_onu') {
      _handleCallOnu(pid);
      return;
    }
    if (action == 'catch_onu') {
      final targetId = payload['targetId']?.toString() ?? '';
      _handleCatchOnu(pid, targetId);
      return;
    }

    final current = _players[_turnIdx];
    if (pid != current.id) return;

    if (action == 'play') {
      final cardId = payload['cardId']?.toString() ?? '';
      final chosenColorName = payload['color']?.toString();
      _handlePlayCard(pid, cardId, chosenColorName);
    } else if (action == 'draw') {
      _handleDrawCard(pid);
    } else if (action == 'pass') {
      _handlePassTurn(pid);
    }
  }

  void _handleCallOnu(String pid) {
    final hand = _hands[pid];
    if (hand == null || hand.length > 2) return;
    _onuSafe[pid] = true;
    final name = _players.firstWhere((p) => p.id == pid).name;
    _statusBanner = '$name shouted Clash!';
    _sync();
  }

  void _handleCatchOnu(String catcherId, String targetId) {
    if (catcherId == targetId) return;
    final hand = _hands[targetId];
    if (hand == null || hand.length != 1 || _onuSafe[targetId] == true) return;
    _giveCards(targetId, 2);
    final catcher = _players.firstWhere((p) => p.id == catcherId).name;
    final target = _players.firstWhere((p) => p.id == targetId).name;
    _statusBanner = '$catcher caught $target! +2 penalty cards!';
    _sync();
  }

  void _handleDrawCard(String pid) {
    if (_drawnPlayableCardId != null) return;
    final card = _popDeckCard();
    if (card == null) {
      _turnIdx = _stepIndex(_turnIdx, 1);
      _statusBanner = 'Deck empty — ${_players[_turnIdx].name}\'s turn.';
      _sync();
      return;
    }
    final hand = _hands[pid]!;
    hand.add(card);
    _onuSafe[pid] = false;

    final top = _discardPile.last;
    if (card.canPlayOn(top, _activeColor)) {
      _drawnPlayableCardId = card.id;
      _statusBanner =
          '${_players[_turnIdx].name} drew a playable card — play or pass!';
    } else {
      _drawnPlayableCardId = null;
      final prevName = _players[_turnIdx].name;
      _turnIdx = _stepIndex(_turnIdx, 1);
      _statusBanner =
          '$prevName drew 1 card. ${_players[_turnIdx].name}\'s turn.';
    }
    _sync();
  }

  void _handlePassTurn(String pid) {
    if (_drawnPlayableCardId == null) return;
    final prevName = _players[_turnIdx].name;
    _drawnPlayableCardId = null;
    _turnIdx = _stepIndex(_turnIdx, 1);
    _statusBanner = '$prevName kept card. ${_players[_turnIdx].name}\'s turn.';
    _sync();
  }

  void _handlePlayCard(String pid, String cardId, String? chosenColorName) {
    final hand = _hands[pid];
    if (hand == null) return;
    final idx = hand.indexWhere((c) => c.id == cardId);
    if (idx < 0) return;

    final card = hand[idx];
    final top = _discardPile.last;
    if (!card.canPlayOn(top, _activeColor)) return;
    if (_drawnPlayableCardId != null && card.id != _drawnPlayableCardId) return;

    hand.removeAt(idx);
    _discardPile.add(card);
    _drawnPlayableCardId = null;

    if (card.isWild) {
      _activeColor = OnuColor.values.firstWhere(
        (c) => c.name == chosenColorName && c != OnuColor.wild,
        orElse: () => OnuColor.red,
      );
    } else {
      _activeColor = card.color;
    }

    if (hand.length != 1) {
      _onuSafe[pid] = false;
    }

    final actor = _players[_turnIdx];

    // Check win!
    if (hand.isEmpty) {
      var pts = 0;
      for (final p in _players) {
        if (p.id == pid) continue;
        for (final remaining in (_hands[p.id] ?? const <OnuCard>[])) {
          pts += remaining.points;
        }
      }
      actor.score += pts;
      _roundPoints = pts;
      _winnerId = pid;
      _phase = 'end';
      _statusBanner = '${actor.name} wins the round (+$pts pts)!';
      _sync();
      return;
    }

    if (card.value == 'skip') {
      final skipped = _players[_stepIndex(_turnIdx, 1)].name;
      _turnIdx = _stepIndex(_turnIdx, 2);
      _statusBanner = '${actor.name} played Skip! $skipped skipped.';
    } else if (card.value == 'reverse') {
      if (_players.length == 2) {
        _turnIdx = _stepIndex(_turnIdx, 2);
        _statusBanner = '${actor.name} played Reverse (acts as Skip)!';
      } else {
        _direction *= -1;
        _turnIdx = _stepIndex(_turnIdx, 1);
        _statusBanner = '${actor.name} reversed direction!';
      }
    } else if (card.value == 'draw2') {
      final victim = _players[_stepIndex(_turnIdx, 1)];
      _giveCards(victim.id, 2);
      _turnIdx = _stepIndex(_turnIdx, 2);
      _statusBanner = '${actor.name} played +2! ${victim.name} draws 2.';
    } else if (card.value == 'wild4') {
      final victim = _players[_stepIndex(_turnIdx, 1)];
      _giveCards(victim.id, 4);
      _turnIdx = _stepIndex(_turnIdx, 2);
      _statusBanner =
          '${actor.name} played Wild +4 (${onuColorName(_activeColor)})! ${victim.name} draws 4.';
    } else if (card.value == 'wild') {
      _turnIdx = _stepIndex(_turnIdx, 1);
      _statusBanner =
          '${actor.name} chose ${onuColorName(_activeColor)}!';
    } else {
      _turnIdx = _stepIndex(_turnIdx, 1);
      _statusBanner =
          '${actor.name} played ${onuColorName(card.color)} ${card.fullLabel}.';
    }

    _sync();
  }

  void _sync() {
    final counts = <String, int>{};
    for (final p in _players) {
      counts[p.id] = _hands[p.id]?.length ?? 0;
    }

    final pub = {
      'phase': _phase,
      'turnPlayerId': _players.isNotEmpty ? _players[_turnIdx].id : '',
      'direction': _direction,
      'activeColor': _activeColor.name,
      'topCard': _discardPile.isNotEmpty ? _discardPile.last.toJson() : null,
      'deckCount': _drawPile.length,
      'cardCounts': counts,
      'onuSafe': _onuSafe,
      'drawnPlayableCardId': _drawnPlayableCardId,
      'status': _statusBanner,
      'winnerId': _winnerId,
      'roundPoints': _roundPoints,
    };

    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      priv[p.id] = {
        'hand': (_hands[p.id] ?? const <OnuCard>[])
            .map((c) => c.toJson())
            .toList(),
      };
    }

    widget.lanSession.pushState(
      pub,
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.lanSession.localPlayerId ?? ''],
      updatedPlayers: _players,
    );
    if (mounted) setState(() {});
  }

  void _dispatch(String action, Map<String, dynamic> payload) {
    final myId = widget.lanSession.localPlayerId ?? '';
    if (isHost) {
      _onClientAction(myId, action, payload);
    } else {
      widget.lanSession.sendAction(action, payload);
    }
  }

  Future<void> _playCardTap(OnuCard card) async {
    if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
    if (card.isWild) {
      final picked = await _pickWildColor();
      if (picked == null) return;
      _dispatch('play', {'cardId': card.id, 'color': picked.name});
    } else {
      _dispatch('play', {'cardId': card.id});
    }
  }

  Future<OnuColor?> _pickWildColor() {
    return showCupertinoModalPopup<OnuColor>(
      context: context,
      builder: (popupCtx) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: LokalTheme.cardElevated(popupCtx),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LokalTheme.border(popupCtx)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Choose Active Color',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: LokalTheme.primaryText(popupCtx),
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.3,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  OnuColor.red,
                  OnuColor.blue,
                  OnuColor.green,
                  OnuColor.yellow,
                ].map((c) {
                  return CupertinoButton(
                    padding: EdgeInsets.zero,
                    color: onuColorValue(c),
                    borderRadius: BorderRadius.circular(14),
                    onPressed: () => Navigator.of(popupCtx).pop(c),
                    child: Text(
                      onuColorName(c),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: c == OnuColor.yellow
                            ? CupertinoColors.black
                            : CupertinoColors.white,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pub = widget.lanSession.publicState;
    final priv = widget.lanSession.privateState;
    final myId = widget.lanSession.localPlayerId ?? '';

    final phase = pub['phase']?.toString() ?? 'play';
    final turnId = pub['turnPlayerId']?.toString() ?? '';
    final isMyTurn = phase == 'play' && turnId == myId;
    final direction = (pub['direction'] as num?)?.toInt() ?? 1;
    final activeColor = OnuColor.values.firstWhere(
      (c) => c.name == pub['activeColor']?.toString(),
      orElse: () => OnuColor.red,
    );
    final topMap = (pub['topCard'] as Map?)?.cast<String, dynamic>();
    final topCard = topMap != null ? OnuCard.fromJson(topMap) : null;
    final deckCount = (pub['deckCount'] as num?)?.toInt() ?? 0;
    final counts = (pub['cardCounts'] as Map?) ?? const {};
    final onuSafeMap = (pub['onuSafe'] as Map?) ?? const {};
    final drawnPlayableId = pub['drawnPlayableCardId']?.toString();
    final statusText = pub['status']?.toString() ?? 'Waiting for host...';
    final winnerId = pub['winnerId']?.toString();
    final roundPts = (pub['roundPoints'] as num?)?.toInt() ?? 0;

    final rawHand = (priv['hand'] as List?) ?? const [];
    final myHand = rawHand
        .whereType<Map>()
        .map((m) => OnuCard.fromJson(m.cast<String, dynamic>()))
        .toList();

    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final cardBg = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final isCompact = MediaQuery.sizeOf(context).height < 540;

    final catchablePlayers = _players.where((p) {
      if (p.id == myId) return false;
      final cnt = (counts[p.id] as num?)?.toInt() ?? 0;
      final safe = onuSafeMap[p.id] == true;
      return cnt == 1 && !safe;
    }).toList();

    final canCallOnu = myHand.length <= 2 &&
        myHand.isNotEmpty &&
        onuSafeMap[myId] != true &&
        phase == 'play';

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Clash!',
              subtitle: direction == 1 ? 'Clockwise ↻' : 'Counter-Clockwise ↺',
              accent: onuColorValue(activeColor),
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
                  title:
                      '${_players.firstWhere((p) => p.id == winnerId, orElse: () => _players.first).name} Wins Clash!',
                  subtitle: 'Scored +$roundPts pts from opponents\' remaining hands.',
                  accent: widget.game.accent,
                  players: _players,
                  canReplay: isHost,
                  onReplay: isHost ? () => widget.lanSession.triggerReplay() : null,
                  onExit: () async {
                    await widget.lanSession.leaveOrClose();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              )
            else ...[
              // Opponent / Player Strip
              SizedBox(
                height: isCompact ? 54 : 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _players.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final p = _players[i];
                    final isTurn = p.id == turnId;
                    final cnt = (counts[p.id] as num?)?.toInt() ?? 0;
                    final isOnu = cnt == 1;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isTurn
                            ? onuColorValue(activeColor).withValues(alpha: 0.16)
                            : cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isTurn
                              ? onuColorValue(activeColor)
                              : border,
                          width: isTurn ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PlayerAvatar(player: p, size: 32),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.id == myId ? '${p.name} (You)' : p.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                              Text(
                                '$cnt ${cnt == 1 ? 'card' : 'cards'}${isOnu ? ' · Clash!' : ''}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isOnu ? LokalTheme.red : secondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 6),

              // Status Banner & Active Color Pill
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                      horizontal: 14, vertical: isCompact ? 6 : 10),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: onuColorValue(activeColor),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Center Table: Draw Pile + Discard Pile
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Draw Pile
                        GestureDetector(
                          onTap: isMyTurn && drawnPlayableId == null
                              ? () {
                                  if (widget.prefs.hapticsEnabled) {
                                    HapticFeedback.selectionClick();
                                  }
                                  _dispatch('draw', {});
                                }
                              : null,
                          child: Opacity(
                            opacity: isMyTurn && drawnPlayableId == null
                                ? 1.0
                                : 0.65,
                            child: Container(
                              width: isCompact ? 80 : 104,
                              height: isCompact ? 114 : 150,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF1F1F29),
                                    Color(0xFF0E0E14)
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isMyTurn && drawnPlayableId == null
                                      ? CupertinoColors.white
                                      : border,
                                  width: isMyTurn && drawnPlayableId == null
                                      ? 2
                                      : 1.2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: LokalTheme.red,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: const Text(
                                      'Clash!',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: CupertinoColors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isMyTurn && drawnPlayableId == null
                                        ? 'TAP DRAW'
                                        : '$deckCount left',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Discard Pile Top Card
                        if (topCard != null)
                          _OnuCardWidget(
                            card: topCard,
                            overrideBorderColor: topCard.isWild
                                ? onuColorValue(activeColor)
                                : null,
                            width: isCompact ? 86 : 112,
                            height: isCompact ? 120 : 158,
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Action Row (ONU!, Catch ONU!, Pass Turn)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (canCallOnu)
                      GlassButton.custom(
                        onTap: () => _dispatch('call_onu', {}),
                        height: 40,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.prominent,
                        tintColor: LokalTheme.red,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18),
                          child: Text(
                            'Call Clash!',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: CupertinoColors.white,
                            ),
                          ),
                        ),
                      ),
                    for (final target in catchablePlayers)
                      GlassButton.custom(
                        onTap: () =>
                            _dispatch('catch_onu', {'targetId': target.id}),
                        height: 40,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.prominent,
                        tintColor: LokalTheme.orange,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'Catch ${target.name} (+2)!',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: CupertinoColors.white,
                            ),
                          ),
                        ),
                      ),
                    if (isMyTurn && drawnPlayableId != null)
                      GlassButton.custom(
                        onTap: () => _dispatch('pass', {}),
                        height: 40,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.filled,
                        tintColor: LokalTheme.blue,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18),
                          child: Text(
                            'Keep & Pass Turn',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: LokalTheme.blue,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Player Hand
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isMyTurn
                          ? 'Your Turn — Tap a highlighted card'
                          : 'Your Hand (${myHand.length})',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isMyTurn ? LokalTheme.green : secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: isCompact ? 108 : 144,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(
                      16, 4, 16, isCompact ? 6 : 12),
                  itemCount: myHand.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final c = myHand[i];
                    final playable = isMyTurn &&
                        topCard != null &&
                        c.canPlayOn(topCard, activeColor) &&
                        (drawnPlayableId == null || drawnPlayableId == c.id);
                    return GestureDetector(
                      onTap: playable ? () => _playCardTap(c) : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        transform: Matrix4.translationValues(
                            0, playable ? (isCompact ? -4 : -8) : 0, 0),
                        child: Opacity(
                          opacity: !isMyTurn || playable ? 1.0 : 0.42,
                          child: _OnuCardWidget(
                            card: c,
                            width: isCompact ? 68 : 86,
                            height: isCompact ? 96 : 124,
                            highlight: playable,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OnuCardWidget extends StatelessWidget {
  final OnuCard card;
  final double width;
  final double height;
  final bool highlight;
  final Color? overrideBorderColor;

  const _OnuCardWidget({
    required this.card,
    required this.width,
    required this.height,
    this.highlight = false,
    this.overrideBorderColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = onuColorValue(card.color);
    final isYellow = card.color == OnuColor.yellow;
    final fg = isYellow ? CupertinoColors.black : CupertinoColors.white;

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: overrideBorderColor ??
              (highlight
                  ? CupertinoColors.white
                  : CupertinoColors.white.withValues(alpha: 0.25)),
          width: overrideBorderColor != null || highlight ? 2.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: highlight ? 0.45 : 0.2),
            blurRadius: highlight ? 14 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 2,
            child: Text(
              card.shortLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
          ),
          Center(
            child: Container(
              width: width * 0.64,
              height: width * 0.64,
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  card.shortLabel,
                  style: TextStyle(
                    fontSize: width * 0.3,
                    fontWeight: FontWeight.w900,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 2,
            child: Text(
              card.shortLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
