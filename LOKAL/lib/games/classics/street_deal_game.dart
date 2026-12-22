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

enum DealDistrict {
  amber,
  cyan,
  pink,
  orange,
  red,
  yellow,
  green,
  indigo,
  transit,
  utility,
}

class DistrictMeta {
  final String name;
  final int requiredCount;
  final List<int> rentSchedule;
  final Color color;
  final bool upgradable;

  const DistrictMeta({
    required this.name,
    required this.requiredCount,
    required this.rentSchedule,
    required this.color,
    this.upgradable = true,
  });
}

const Map<DealDistrict, DistrictMeta> kDistricts = {
  DealDistrict.amber: DistrictMeta(
    name: 'Old Quarter',
    requiredCount: 2,
    rentSchedule: [1, 2],
    color: Color(0xFF9A6B42),
  ),
  DealDistrict.cyan: DistrictMeta(
    name: 'Harborfront',
    requiredCount: 3,
    rentSchedule: [1, 2, 3],
    color: Color(0xFF5AC8FA),
  ),
  DealDistrict.pink: DistrictMeta(
    name: 'Neon Row',
    requiredCount: 3,
    rentSchedule: [1, 2, 4],
    color: Color(0xFFFF375F),
  ),
  DealDistrict.orange: DistrictMeta(
    name: 'Market District',
    requiredCount: 3,
    rentSchedule: [1, 3, 5],
    color: Color(0xFFFF9500),
  ),
  DealDistrict.red: DistrictMeta(
    name: 'Midtown',
    requiredCount: 3,
    rentSchedule: [2, 3, 6],
    color: Color(0xFFFF3B30),
  ),
  DealDistrict.yellow: DistrictMeta(
    name: 'Sunbelt',
    requiredCount: 3,
    rentSchedule: [2, 4, 6],
    color: Color(0xFFFFCC00),
  ),
  DealDistrict.green: DistrictMeta(
    name: 'Highlands',
    requiredCount: 3,
    rentSchedule: [2, 4, 7],
    color: Color(0xFF30D158),
  ),
  DealDistrict.indigo: DistrictMeta(
    name: 'Skyline',
    requiredCount: 2,
    rentSchedule: [3, 8],
    color: Color(0xFF5E5CE6),
  ),
  DealDistrict.transit: DistrictMeta(
    name: 'Transit Lines',
    requiredCount: 4,
    rentSchedule: [1, 2, 3, 4],
    color: Color(0xFF8E8E93),
    upgradable: false,
  ),
  DealDistrict.utility: DistrictMeta(
    name: 'City Grid',
    requiredCount: 2,
    rentSchedule: [1, 2],
    color: Color(0xFF64D2FF),
    upgradable: false,
  ),
};

enum DealCardKind { cash, property, wild, action }

class DealCard {
  final String id;
  final DealCardKind kind;
  final String title;
  final int value;
  final DealDistrict? district;
  final List<DealDistrict> wildDistricts;
  final String? actionType;
  // actionTypes: quick_draw, payday, block_party, sneak_grab, swap_deal,
  // takeover, block, rent_dual, rent_omni, double_rent, cottage, manor

  const DealCard({
    required this.id,
    required this.kind,
    required this.title,
    required this.value,
    this.district,
    this.wildDistricts = const [],
    this.actionType,
  });

  bool get isPropertyLike =>
      kind == DealCardKind.property || kind == DealCardKind.wild;

  bool get isOmniWild =>
      kind == DealCardKind.wild &&
      wildDistricts.length == DealDistrict.values.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'k': kind.name,
        't': title,
        'v': value,
        if (district != null) 'd': district!.name,
        if (wildDistricts.isNotEmpty)
          'wd': wildDistricts.map((e) => e.name).toList(),
        if (actionType != null) 'a': actionType,
      };

  static DealCard fromJson(Map<String, dynamic> m) {
    final kind = DealCardKind.values.firstWhere(
      (e) => e.name == m['k']?.toString(),
      orElse: () => DealCardKind.cash,
    );
    final dStr = m['d']?.toString();
    final d = dStr == null
        ? null
        : DealDistrict.values.firstWhere(
            (e) => e.name == dStr,
            orElse: () => DealDistrict.amber,
          );
    final rawWd = (m['wd'] as List?) ?? const [];
    final wd = rawWd
        .map((e) => DealDistrict.values.firstWhere(
              (d) => d.name == e.toString(),
              orElse: () => DealDistrict.amber,
            ))
        .toList();
    return DealCard(
      id: m['id']?.toString() ?? '',
      kind: kind,
      title: m['t']?.toString() ?? '',
      value: (m['v'] as num?)?.toInt() ?? 1,
      district: d,
      wildDistricts: wd,
      actionType: m['a']?.toString(),
    );
  }
}

class PendingAction {
  final String actorId;
  final String targetId;
  final String actionType;
  final String label;
  final int amount;
  final String? targetCardId;
  final String? giveCardId;
  final DealDistrict? targetDistrict;
  final int blockCount;
  final bool awaitingActorCounter;

  const PendingAction({
    required this.actorId,
    required this.targetId,
    required this.actionType,
    required this.label,
    this.amount = 0,
    this.targetCardId,
    this.giveCardId,
    this.targetDistrict,
    this.blockCount = 0,
    this.awaitingActorCounter = false,
  });

  String get responderId => awaitingActorCounter ? actorId : targetId;

  Map<String, dynamic> toJson() => {
        'actorId': actorId,
        'targetId': targetId,
        'actionType': actionType,
        'label': label,
        'amount': amount,
        if (targetCardId != null) 'targetCardId': targetCardId,
        if (giveCardId != null) 'giveCardId': giveCardId,
        if (targetDistrict != null) 'targetDistrict': targetDistrict!.name,
        'blockCount': blockCount,
        'awaitingActorCounter': awaitingActorCounter,
      };

  static PendingAction fromJson(Map<String, dynamic> m) {
    final td = m['targetDistrict']?.toString();
    return PendingAction(
      actorId: m['actorId']?.toString() ?? '',
      targetId: m['targetId']?.toString() ?? '',
      actionType: m['actionType']?.toString() ?? '',
      label: m['label']?.toString() ?? '',
      amount: (m['amount'] as num?)?.toInt() ?? 0,
      targetCardId: m['targetCardId']?.toString(),
      giveCardId: m['giveCardId']?.toString(),
      targetDistrict: td == null
          ? null
          : DealDistrict.values.firstWhere(
              (e) => e.name == td,
              orElse: () => DealDistrict.amber,
            ),
      blockCount: (m['blockCount'] as num?)?.toInt() ?? 0,
      awaitingActorCounter: m['awaitingActorCounter'] == true,
    );
  }
}

class StreetDealGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const StreetDealGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<StreetDealGameScreen> createState() => _StreetDealGameScreenState();
}

class _StreetDealGameScreenState extends State<StreetDealGameScreen> {
  final _rng = Random();
  late List<Player> _players;

  List<DealCard> _drawPile = [];
  List<DealCard> _discardPile = [];
  final Map<String, List<DealCard>> _hands = {};
  final Map<String, List<DealCard>> _banks = {};
  final Map<String, Map<DealDistrict, List<DealCard>>> _boards = {};
  final Map<String, Map<DealDistrict, int>> _upgrades = {};

  int _turnIdx = 0;
  int _playsLeft = 3;
  bool _doubleRentArmed = false;
  final List<PendingAction> _pendingQueue = [];
  String _phase = 'play'; // play, discard, end
  String? _winnerId;
  String _statusBanner = 'Collect 3 complete districts of different colors!';

  // Client local payment selection
  final Set<String> _selectedPayIds = {};
  final Set<String> _selectedDiscardIds = {};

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

  List<DealCard> _buildDeck() {
    final deck = <DealCard>[];
    var seq = 0;
    void add(DealCard c, [int count = 1]) {
      for (var i = 0; i < count; i++) {
        deck.add(DealCard(
          id: 'sd_${seq++}',
          kind: c.kind,
          title: c.title,
          value: c.value,
          district: c.district,
          wildDistricts: c.wildDistricts,
          actionType: c.actionType,
        ));
      }
    }

    // Cash (20)
    add(const DealCard(id: '', kind: DealCardKind.cash, title: '\$1M Note', value: 1), 6);
    add(const DealCard(id: '', kind: DealCardKind.cash, title: '\$2M Note', value: 2), 5);
    add(const DealCard(id: '', kind: DealCardKind.cash, title: '\$3M Note', value: 3), 3);
    add(const DealCard(id: '', kind: DealCardKind.cash, title: '\$4M Note', value: 4), 3);
    add(const DealCard(id: '', kind: DealCardKind.cash, title: '\$5M Note', value: 5), 2);
    add(const DealCard(id: '', kind: DealCardKind.cash, title: '\$10M Note', value: 10), 1);

    // Properties (28)
    void prop(DealDistrict d, String name, int val) => add(DealCard(
          id: '',
          kind: DealCardKind.property,
          title: name,
          value: val,
          district: d,
        ));
    prop(DealDistrict.amber, 'Cobble Alley', 1);
    prop(DealDistrict.amber, 'Lantern Lane', 1);
    prop(DealDistrict.cyan, 'Pier 7', 1);
    prop(DealDistrict.cyan, 'Saltwater Quay', 1);
    prop(DealDistrict.cyan, 'Tidewater Ave', 1);
    prop(DealDistrict.pink, 'Velvet Blvd', 2);
    prop(DealDistrict.pink, 'Arcade Plaza', 2);
    prop(DealDistrict.pink, 'Synth Street', 2);
    prop(DealDistrict.orange, 'Spice Bazaar', 2);
    prop(DealDistrict.orange, 'Clocktower Sq', 2);
    prop(DealDistrict.orange, 'Bakers Row', 2);
    prop(DealDistrict.red, 'Metro Crossing', 3);
    prop(DealDistrict.red, 'Signal Hill', 3);
    prop(DealDistrict.red, 'Grand Arcade', 3);
    prop(DealDistrict.yellow, 'Palm Terrace', 3);
    prop(DealDistrict.yellow, 'Golden Mile', 3);
    prop(DealDistrict.yellow, 'Marina Walk', 3);
    prop(DealDistrict.green, 'Cedar Park', 4);
    prop(DealDistrict.green, 'Emerald Ridge', 4);
    prop(DealDistrict.green, 'Summit View', 4);
    prop(DealDistrict.indigo, 'Crown Tower', 4);
    prop(DealDistrict.indigo, 'Apex Penthouse', 4);
    prop(DealDistrict.transit, 'North Line', 2);
    prop(DealDistrict.transit, 'South Line', 2);
    prop(DealDistrict.transit, 'East Loop', 2);
    prop(DealDistrict.transit, 'West Express', 2);
    prop(DealDistrict.utility, 'Solar Plant', 2);
    prop(DealDistrict.utility, 'Water Works', 2);

    // Wilds (11)
    void wild(List<DealDistrict> ds, int val, String label) => add(DealCard(
          id: '',
          kind: DealCardKind.wild,
          title: label,
          value: val,
          wildDistricts: ds,
        ));
    wild([DealDistrict.amber, DealDistrict.cyan], 1, 'Quarter / Harbor');
    wild([DealDistrict.pink, DealDistrict.orange], 2, 'Neon / Market');
    wild([DealDistrict.pink, DealDistrict.orange], 2, 'Neon / Market');
    wild([DealDistrict.red, DealDistrict.yellow], 3, 'Midtown / Sunbelt');
    wild([DealDistrict.red, DealDistrict.yellow], 3, 'Midtown / Sunbelt');
    wild([DealDistrict.green, DealDistrict.indigo], 4, 'Highlands / Skyline');
    wild([DealDistrict.cyan, DealDistrict.transit], 4, 'Harbor / Transit');
    wild([DealDistrict.green, DealDistrict.transit], 4, 'Highlands / Transit');
    wild([DealDistrict.utility, DealDistrict.transit], 2, 'Grid / Transit');
    add(
      const DealCard(
        id: '',
        kind: DealCardKind.wild,
        title: 'Omni District Wild',
        value: 0,
        wildDistricts: DealDistrict.values,
      ),
      2,
    );

    // Actions (34)
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Quick Draw', value: 1, actionType: 'quick_draw'), 10);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Payday (\$5M)', value: 3, actionType: 'payday'), 3);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Block Party (\$2M)', value: 2, actionType: 'block_party'), 3);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Sneak Grab', value: 3, actionType: 'sneak_grab'), 3);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Swap Deal', value: 3, actionType: 'swap_deal'), 3);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Hostile Takeover', value: 5, actionType: 'takeover'), 2);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Block!', value: 4, actionType: 'block'), 3);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Double Rent', value: 1, actionType: 'double_rent'), 2);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Cottage (+3M)', value: 3, actionType: 'cottage'), 3);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Manor (+4M)', value: 4, actionType: 'manor'), 2);
    add(const DealCard(id: '', kind: DealCardKind.action, title: 'Omni Rent', value: 3, actionType: 'rent_omni'), 3);

    void dualRent(DealDistrict a, DealDistrict b) => add(
          DealCard(
            id: '',
            kind: DealCardKind.action,
            title: 'Rent',
            value: 1,
            wildDistricts: [a, b],
            actionType: 'rent_dual',
          ),
          2,
        );
    dualRent(DealDistrict.amber, DealDistrict.cyan);
    dualRent(DealDistrict.pink, DealDistrict.orange);
    dualRent(DealDistrict.red, DealDistrict.yellow);
    dualRent(DealDistrict.green, DealDistrict.indigo);
    dualRent(DealDistrict.transit, DealDistrict.utility);

    deck.shuffle(_rng);
    return deck;
  }

  DealCard? _drawOne() {
    if (_drawPile.isEmpty) {
      if (_discardPile.isEmpty) return null;
      _drawPile = List<DealCard>.from(_discardPile)..shuffle(_rng);
      _discardPile = [];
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
    _banks.clear();
    _boards.clear();
    _upgrades.clear();
    _pendingQueue.clear();
    _turnIdx = 0;
    _playsLeft = 3;
    _doubleRentArmed = false;
    _phase = 'play';
    _winnerId = null;

    for (final p in _players) {
      final h = <DealCard>[];
      for (var i = 0; i < 5; i++) {
        final c = _drawOne();
        if (c != null) h.add(c);
      }
      _hands[p.id] = h;
      _banks[p.id] = [];
      _boards[p.id] = {};
      _upgrades[p.id] = {};
    }

    _beginTurnDraw();
  }

  void _beginTurnDraw() {
    final p = _players[_turnIdx];
    final hand = _hands[p.id]!;
    final count = hand.isEmpty ? 5 : 2;
    for (var i = 0; i < count; i++) {
      final c = _drawOne();
      if (c != null) hand.add(c);
    }
    _playsLeft = 3;
    _doubleRentArmed = false;
    _phase = 'play';
    _statusBanner = '${p.name} drew $count cards — up to 3 plays.';
    _sync();
  }

  bool _isDistrictComplete(String pid, DealDistrict d) {
    final list = _boards[pid]?[d] ?? const [];
    return list.length >= kDistricts[d]!.requiredCount;
  }

  int _completeSetCount(String pid) {
    var count = 0;
    final board = _boards[pid] ?? const {};
    for (final d in board.keys) {
      if (_isDistrictComplete(pid, d)) count++;
    }
    return count;
  }

  int _calcRent(String pid, DealDistrict d) {
    final list = _boards[pid]?[d] ?? const [];
    if (list.isEmpty) return 0;
    final meta = kDistricts[d]!;
    final idx = (list.length - 1).clamp(0, meta.rentSchedule.length - 1);
    final base = meta.rentSchedule[idx];
    final up = _upgrades[pid]?[d] ?? 0; // 1=cottage(+3), 2=cottage+manor(+7)
    final bonus = up == 1 ? 3 : (up >= 2 ? 7 : 0);
    return base + bonus;
  }

  void _checkWin(String pid) {
    if (_completeSetCount(pid) >= 3) {
      final p = _players.firstWhere((e) => e.id == pid);
      p.score += 1;
      _winnerId = pid;
      _phase = 'end';
      _pendingQueue.clear();
      _statusBanner = '${p.name} completed 3 districts and wins!';
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (_phase == 'end') return;

    // Handle Pending Action response (Block! or Pay Debt or Accept)
    if (_pendingQueue.isNotEmpty) {
      final top = _pendingQueue.first;
      if (pid != top.responderId) return;

      if (action == 'respond_block') {
        final hand = _hands[pid]!;
        final idx = hand.indexWhere((c) => c.actionType == 'block');
        if (idx < 0) return;
        final blockCard = hand.removeAt(idx);
        _discardPile.add(blockCard);

        final nextCount = top.blockCount + 1;
        final actorHasBlock =
            (_hands[top.actorId] ?? []).any((c) => c.actionType == 'block');
        final targetHasBlock =
            (_hands[top.targetId] ?? []).any((c) => c.actionType == 'block');
        final nextResponderHasBlock =
            top.awaitingActorCounter ? targetHasBlock : actorHasBlock;

        final responderName = _players.firstWhere((p) => p.id == pid).name;
        if (nextResponderHasBlock) {
          _pendingQueue[0] = PendingAction(
            actorId: top.actorId,
            targetId: top.targetId,
            actionType: top.actionType,
            label: top.label,
            amount: top.amount,
            targetCardId: top.targetCardId,
            giveCardId: top.giveCardId,
            targetDistrict: top.targetDistrict,
            blockCount: nextCount,
            awaitingActorCounter: !top.awaitingActorCounter,
          );
          _statusBanner = '$responderName played Block! Counter or accept?';
          _sync();
          return;
        }

        // Odd blockCount = action cancelled; even = action proceeds
        if (nextCount.isOdd) {
          _pendingQueue.removeAt(0);
          _statusBanner = '$responderName blocked ${top.label}!';
          _afterPendingResolved();
        } else {
          _executePendingEffect(top);
        }
        return;
      }

      if (action == 'accept_pending') {
        // Odd blockCount and actor accepts -> cancelled
        if (top.awaitingActorCounter && top.blockCount.isOdd) {
          _pendingQueue.removeAt(0);
          _statusBanner = '${top.label} was blocked!';
          _afterPendingResolved();
          return;
        }
        // If debt action, target pays selected cards; otherwise execute steal/swap
        if (top.amount > 0) {
          final payIds = ((payload['cardIds'] as List?) ?? const [])
              .map((e) => e.toString())
              .toSet();
          _settleDebt(top.targetId, top.actorId, top.amount, payIds);
          _pendingQueue.removeAt(0);
          _afterPendingResolved();
        } else {
          _executePendingEffect(top);
        }
        return;
      }
      return;
    }

    final current = _players[_turnIdx];
    if (pid != current.id) return;

    if (_phase == 'discard') {
      if (action == 'discard') {
        final ids = ((payload['cardIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .toSet();
        final hand = _hands[pid]!;
        final need = hand.length - 7;
        if (ids.length < need) return;
        hand.removeWhere((c) {
          if (ids.contains(c.id)) {
            _discardPile.add(c);
            return true;
          }
          return false;
        });
        if (hand.length <= 7) {
          _advanceTurn();
        } else {
          _sync();
        }
      }
      return;
    }

    if (action == 'end_turn') {
      _tryEndTurn();
      return;
    }

    if (action == 'move_wild') {
      final cardId = payload['cardId']?.toString() ?? '';
      final toStr = payload['toDistrict']?.toString() ?? '';
      final toD = DealDistrict.values.firstWhere(
        (e) => e.name == toStr,
        orElse: () => DealDistrict.amber,
      );
      final board = _boards[pid]!;
      DealCard? found;
      DealDistrict? fromD;
      for (final entry in board.entries) {
        final idx = entry.value.indexWhere((c) => c.id == cardId);
        if (idx >= 0) {
          found = entry.value[idx];
          fromD = entry.key;
          break;
        }
      }
      if (found != null &&
          fromD != null &&
          found.kind == DealCardKind.wild &&
          found.wildDistricts.contains(toD)) {
        board[fromD]!.removeWhere((c) => c.id == cardId);
        if (board[fromD]!.isEmpty) board.remove(fromD);
        board.putIfAbsent(toD, () => []).add(found);
        _statusBanner = '${current.name} moved ${found.title}.';
        _checkWin(pid);
        _sync();
      }
      return;
    }

    if (_playsLeft <= 0) return;

    final hand = _hands[pid]!;
    final cardId = payload['cardId']?.toString() ?? '';
    final idx = hand.indexWhere((c) => c.id == cardId);
    if (idx < 0) return;
    final card = hand[idx];
    final mode = payload['mode']?.toString() ?? 'play';

    if (mode == 'bank') {
      if (card.isPropertyLike || card.value <= 0) return;
      hand.removeAt(idx);
      _banks[pid]!.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      _statusBanner = '${current.name} banked \$${card.value}M.';
      _sync();
      return;
    }

    if (card.isPropertyLike) {
      final dStr = payload['district']?.toString();
      final targetD = card.kind == DealCardKind.property
          ? card.district!
          : DealDistrict.values.firstWhere(
              (e) => e.name == dStr && card.wildDistricts.contains(e),
              orElse: () => card.wildDistricts.first,
            );
      hand.removeAt(idx);
      _boards[pid]!.putIfAbsent(targetD, () => []).add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      _statusBanner =
          '${current.name} placed ${card.title} in ${kDistricts[targetD]!.name}.';
      _checkWin(pid);
      _sync();
      return;
    }

    // Action cards
    final act = card.actionType ?? '';
    if (act == 'quick_draw') {
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      for (var i = 0; i < 2; i++) {
        final c = _drawOne();
        if (c != null) hand.add(c);
      }
      _statusBanner = '${current.name} played Quick Draw (+2 cards)!';
      _sync();
      return;
    }

    if (act == 'double_rent') {
      if (_playsLeft < 2) return;
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = true;
      _statusBanner = '${current.name} armed Double Rent! Play a Rent card next.';
      _sync();
      return;
    }

    if (act == 'cottage' || act == 'manor') {
      final dStr = payload['district']?.toString() ?? '';
      final d = DealDistrict.values.firstWhere(
        (e) => e.name == dStr,
        orElse: () => DealDistrict.amber,
      );
      if (!kDistricts[d]!.upgradable || !_isDistrictComplete(pid, d)) return;
      final curUp = _upgrades[pid]?[d] ?? 0;
      if (act == 'cottage' && curUp != 0) return;
      if (act == 'manor' && curUp != 1) return;
      hand.removeAt(idx);
      _discardPile.add(card);
      _upgrades[pid]![d] = act == 'cottage' ? 1 : 2;
      _playsLeft--;
      _doubleRentArmed = false;
      _statusBanner =
          '${current.name} upgraded ${kDistricts[d]!.name} with ${card.title}!';
      _sync();
      return;
    }

    if (act == 'payday') {
      final targetId = payload['targetId']?.toString() ?? '';
      if (targetId.isEmpty || targetId == pid) return;
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      final targetName = _players.firstWhere((p) => p.id == targetId).name;
      _pendingQueue.add(PendingAction(
        actorId: pid,
        targetId: targetId,
        actionType: 'debt',
        label: 'Payday (\$5M)',
        amount: 5,
      ));
      _statusBanner = '${current.name} hit $targetName with Payday (\$5M)!';
      _sync();
      return;
    }

    if (act == 'block_party') {
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      for (final other in _players) {
        if (other.id == pid) continue;
        _pendingQueue.add(PendingAction(
          actorId: pid,
          targetId: other.id,
          actionType: 'debt',
          label: 'Block Party (\$2M)',
          amount: 2,
        ));
      }
      _statusBanner = '${current.name} threw a Block Party (\$2M from all)!';
      _sync();
      return;
    }

    if (act == 'rent_dual' || act == 'rent_omni') {
      final dStr = payload['district']?.toString() ?? '';
      final d = DealDistrict.values.firstWhere(
        (e) => e.name == dStr,
        orElse: () => DealDistrict.amber,
      );
      if ((_boards[pid]?[d] ?? const []).isEmpty) return;
      if (act == 'rent_dual' && !card.wildDistricts.contains(d)) return;
      var rent = _calcRent(pid, d);
      if (_doubleRentArmed) rent *= 2;
      _doubleRentArmed = false;
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;

      if (act == 'rent_omni') {
        final targetId = payload['targetId']?.toString() ?? '';
        if (targetId.isEmpty || targetId == pid) return;
        _pendingQueue.add(PendingAction(
          actorId: pid,
          targetId: targetId,
          actionType: 'debt',
          label: '${kDistricts[d]!.name} Rent (\$$rent M)',
          amount: rent,
        ));
      } else {
        for (final other in _players) {
          if (other.id == pid) continue;
          _pendingQueue.add(PendingAction(
            actorId: pid,
            targetId: other.id,
            actionType: 'debt',
            label: '${kDistricts[d]!.name} Rent (\$$rent M)',
            amount: rent,
          ));
        }
      }
      _statusBanner =
          '${current.name} charged \$$rent M rent on ${kDistricts[d]!.name}!';
      _sync();
      return;
    }

    if (act == 'sneak_grab') {
      final targetId = payload['targetId']?.toString() ?? '';
      final targetCardId = payload['targetCardId']?.toString() ?? '';
      if (targetId.isEmpty || targetId == pid || targetCardId.isEmpty) return;
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      _pendingQueue.add(PendingAction(
        actorId: pid,
        targetId: targetId,
        actionType: 'sneak_grab',
        label: 'Sneak Grab',
        targetCardId: targetCardId,
      ));
      _statusBanner = '${current.name} played Sneak Grab!';
      _sync();
      return;
    }

    if (act == 'swap_deal') {
      final targetId = payload['targetId']?.toString() ?? '';
      final targetCardId = payload['targetCardId']?.toString() ?? '';
      final giveCardId = payload['giveCardId']?.toString() ?? '';
      if (targetId.isEmpty ||
          targetId == pid ||
          targetCardId.isEmpty ||
          giveCardId.isEmpty) return;
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      _pendingQueue.add(PendingAction(
        actorId: pid,
        targetId: targetId,
        actionType: 'swap_deal',
        label: 'Swap Deal',
        targetCardId: targetCardId,
        giveCardId: giveCardId,
      ));
      _statusBanner = '${current.name} played Swap Deal!';
      _sync();
      return;
    }

    if (act == 'takeover') {
      final targetId = payload['targetId']?.toString() ?? '';
      final dStr = payload['district']?.toString() ?? '';
      final d = DealDistrict.values.firstWhere(
        (e) => e.name == dStr,
        orElse: () => DealDistrict.amber,
      );
      if (targetId.isEmpty ||
          targetId == pid ||
          !_isDistrictComplete(targetId, d)) return;
      hand.removeAt(idx);
      _discardPile.add(card);
      _playsLeft--;
      _doubleRentArmed = false;
      _pendingQueue.add(PendingAction(
        actorId: pid,
        targetId: targetId,
        actionType: 'takeover',
        label: 'Hostile Takeover',
        targetDistrict: d,
      ));
      _statusBanner =
          '${current.name} launched Hostile Takeover on ${kDistricts[d]!.name}!';
      _sync();
      return;
    }
  }

  void _executePendingEffect(PendingAction pa) {
    _pendingQueue.removeAt(0);
    if (pa.actionType == 'sneak_grab' && pa.targetCardId != null) {
      final moved = _removePropertyCard(pa.targetId, pa.targetCardId!);
      if (moved != null) {
        final d = moved.kind == DealCardKind.property
            ? moved.district!
            : moved.wildDistricts.first;
        _boards[pa.actorId]!.putIfAbsent(d, () => []).add(moved);
        _statusBanner = 'Sneak Grab succeeded: took ${moved.title}!';
        _checkWin(pa.actorId);
      }
    } else if (pa.actionType == 'swap_deal' &&
        pa.targetCardId != null &&
        pa.giveCardId != null) {
      final taken = _removePropertyCard(pa.targetId, pa.targetCardId!);
      final given = _removePropertyCard(pa.actorId, pa.giveCardId!);
      if (taken != null && given != null) {
        final d1 = taken.kind == DealCardKind.property
            ? taken.district!
            : taken.wildDistricts.first;
        final d2 = given.kind == DealCardKind.property
            ? given.district!
            : given.wildDistricts.first;
        _boards[pa.actorId]!.putIfAbsent(d1, () => []).add(taken);
        _boards[pa.targetId]!.putIfAbsent(d2, () => []).add(given);
        _statusBanner = 'Swapped ${given.title} for ${taken.title}!';
        _checkWin(pa.actorId);
        _checkWin(pa.targetId);
      }
    } else if (pa.actionType == 'takeover' && pa.targetDistrict != null) {
      final d = pa.targetDistrict!;
      final stolen = _boards[pa.targetId]?.remove(d);
      if (stolen != null) {
        _boards[pa.actorId]!.putIfAbsent(d, () => []).addAll(stolen);
        final up = _upgrades[pa.targetId]?.remove(d) ?? 0;
        if (up > 0) _upgrades[pa.actorId]![d] = up;
        _statusBanner =
            'Hostile Takeover stole ${kDistricts[d]!.name}!';
        _checkWin(pa.actorId);
      }
    }
    _afterPendingResolved();
  }

  DealCard? _removePropertyCard(String pid, String cardId) {
    final board = _boards[pid];
    if (board == null) return null;
    for (final entry in board.entries.toList()) {
      final idx = entry.value.indexWhere((c) => c.id == cardId);
      if (idx >= 0) {
        final c = entry.value.removeAt(idx);
        if (entry.value.isEmpty) board.remove(entry.key);
        return c;
      }
    }
    return null;
  }

  void _settleDebt(
      String payerId, String receiverId, int amount, Set<String> chosenIds) {
    final bank = _banks[payerId]!;
    final board = _boards[payerId]!;
    var totalAvailable = 0;
    for (final c in bank) {
      totalAvailable += c.value;
    }
    for (final list in board.values) {
      for (final c in list) {
        totalAvailable += c.value;
      }
    }

    if (totalAvailable == 0) {
      _statusBanner =
          '${_players.firstWhere((p) => p.id == payerId).name} had nothing to pay!';
      return;
    }

    var paid = 0;
    // Transfer selected bank cards
    bank.removeWhere((c) {
      if (chosenIds.contains(c.id)) {
        _banks[receiverId]!.add(c);
        paid += c.value;
        return true;
      }
      return false;
    });

    // Transfer selected properties
    for (final entry in board.entries.toList()) {
      entry.value.removeWhere((c) {
        if (chosenIds.contains(c.id)) {
          final destD = c.kind == DealCardKind.property
              ? c.district!
              : entry.key;
          _boards[receiverId]!.putIfAbsent(destD, () => []).add(c);
          paid += c.value;
          return true;
        }
        return false;
      });
      if (entry.value.isEmpty) board.remove(entry.key);
    }

    // If player selected less than required and still has assets, auto-fill from bank then board
    if (paid < amount && paid < totalAvailable) {
      while (paid < amount && bank.isNotEmpty) {
        final c = bank.removeAt(0);
        _banks[receiverId]!.add(c);
        paid += c.value;
      }
      for (final entry in board.entries.toList()) {
        while (paid < amount && entry.value.isNotEmpty) {
          final c = entry.value.removeAt(0);
          final destD =
              c.kind == DealCardKind.property ? c.district! : entry.key;
          _boards[receiverId]!.putIfAbsent(destD, () => []).add(c);
          paid += c.value;
        }
        if (entry.value.isEmpty) board.remove(entry.key);
      }
    }

    _statusBanner =
        '${_players.firstWhere((p) => p.id == payerId).name} paid \$$paid M.';
    _checkWin(receiverId);
  }

  void _afterPendingResolved() {
    if (_phase == 'end') {
      _sync();
      return;
    }
    if (_pendingQueue.isEmpty && _playsLeft <= 0) {
      _tryEndTurn();
    } else {
      _sync();
    }
  }

  void _tryEndTurn() {
    final pid = _players[_turnIdx].id;
    final hand = _hands[pid]!;
    if (hand.length > 7) {
      _phase = 'discard';
      _statusBanner =
          '${_players[_turnIdx].name} must discard down to 7 cards.';
      _sync();
    } else {
      _advanceTurn();
    }
  }

  void _advanceTurn() {
    _turnIdx = (_turnIdx + 1) % _players.length;
    _beginTurnDraw();
  }

  void _sync() {
    final pub = {
      'phase': _phase,
      'turnPlayerId': _players[_turnIdx].id,
      'playsLeft': _playsLeft,
      'doubleRentArmed': _doubleRentArmed,
      'deckCount': _drawPile.length,
      'status': _statusBanner,
      'winnerId': _winnerId,
      'pending':
          _pendingQueue.isNotEmpty ? _pendingQueue.first.toJson() : null,
      'banks': _banks.map(
        (k, v) => MapEntry(k, v.map((c) => c.toJson()).toList()),
      ),
      'boards': _boards.map(
        (k, v) => MapEntry(
          k,
          v.map((d, list) =>
              MapEntry(d.name, list.map((c) => c.toJson()).toList())),
        ),
      ),
      'upgrades': _upgrades.map(
        (k, v) => MapEntry(k, v.map((d, u) => MapEntry(d.name, u))),
      ),
      'handCounts': _hands.map((k, v) => MapEntry(k, v.length)),
    };

    final priv = <String, Map<String, dynamic>>{};
    for (final p in _players) {
      priv[p.id] = {
        'hand': (_hands[p.id] ?? const <DealCard>[])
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

  Future<void> _onHandCardTap(
    DealCard card,
    Map<String, dynamic> pub,
  ) async {
    final myId = widget.lanSession.localPlayerId ?? '';
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();

    if (card.kind == DealCardKind.cash) {
      _dispatch('play', {'cardId': card.id, 'mode': 'bank'});
      return;
    }

    if (card.kind == DealCardKind.property) {
      _dispatch('play', {'cardId': card.id, 'mode': 'play'});
      return;
    }

    if (card.kind == DealCardKind.wild) {
      final chosen = await _pickDistrictModal(
        'Place Wild Card',
        card.wildDistricts,
      );
      if (chosen == null) return;
      _dispatch('play', {
        'cardId': card.id,
        'mode': 'play',
        'district': chosen.name,
      });
      return;
    }

    // Action card: choose Play Action vs Bank as Cash
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(card.title),
        message: Text('Play its action or bank permanently as \$${card.value}M?'),
        actions: [
          if (card.actionType != 'block')
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop('play'),
              child: const Text('Play Action'),
            ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop('bank'),
            child: Text('Bank as \$${card.value}M Cash'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'bank') {
      _dispatch('play', {'cardId': card.id, 'mode': 'bank'});
      return;
    }

    final act = card.actionType ?? '';
    if (act == 'quick_draw' || act == 'double_rent' || act == 'block_party') {
      _dispatch('play', {'cardId': card.id, 'mode': 'play'});
      return;
    }

    if (act == 'payday') {
      final target = await _pickOpponentModal('Charge \$5M Payday to:', myId);
      if (target == null) return;
      _dispatch('play', {'cardId': card.id, 'targetId': target.id});
      return;
    }

    final boards = (pub['boards'] as Map?) ?? const {};
    final myBoard = _parseBoard(boards[myId]);

    if (act == 'rent_dual' || act == 'rent_omni') {
      final eligible = myBoard.keys
          .where((d) =>
              myBoard[d]!.isNotEmpty &&
              (act == 'rent_omni' || card.wildDistricts.contains(d)))
          .toList();
      if (eligible.isEmpty) return;
      final d = eligible.length == 1
          ? eligible.first
          : await _pickDistrictModal('Charge Rent For:', eligible);
      if (d == null) return;
      if (act == 'rent_omni') {
        final target = await _pickOpponentModal('Charge Omni Rent to:', myId);
        if (target == null) return;
        _dispatch('play', {
          'cardId': card.id,
          'district': d.name,
          'targetId': target.id,
        });
      } else {
        _dispatch('play', {'cardId': card.id, 'district': d.name});
      }
      return;
    }

    if (act == 'cottage' || act == 'manor') {
      final upgrades = _parseUpgrades(((pub['upgrades'] as Map?) ?? const {})[myId]);
      final eligible = myBoard.keys.where((d) {
        if (!kDistricts[d]!.upgradable) return false;
        if (myBoard[d]!.length < kDistricts[d]!.requiredCount) return false;
        final u = upgrades[d] ?? 0;
        return act == 'cottage' ? u == 0 : u == 1;
      }).toList();
      if (eligible.isEmpty) return;
      final d = eligible.length == 1
          ? eligible.first
          : await _pickDistrictModal('Upgrade Complete District:', eligible);
      if (d == null) return;
      _dispatch('play', {'cardId': card.id, 'district': d.name});
      return;
    }

    if (act == 'sneak_grab' || act == 'swap_deal') {
      final pick = await _pickOpponentPropertyModal(
        title: act == 'sneak_grab'
            ? 'Steal an incomplete property:'
            : 'Pick opponent property to swap:',
        myId: myId,
        boardsRaw: boards,
        completeOnly: false,
      );
      if (pick == null) return;
      if (act == 'sneak_grab') {
        _dispatch('play', {
          'cardId': card.id,
          'targetId': pick.$1,
          'targetCardId': pick.$2.id,
        });
      } else {
        final myProps = myBoard.values.expand((e) => e).toList();
        if (myProps.isEmpty) return;
        final give = await _pickOwnPropertyModal(myProps);
        if (give == null) return;
        _dispatch('play', {
          'cardId': card.id,
          'targetId': pick.$1,
          'targetCardId': pick.$2.id,
          'giveCardId': give.id,
        });
      }
      return;
    }

    if (act == 'takeover') {
      final target = await _pickCompleteDistrictModal(myId, boards);
      if (target == null) return;
      _dispatch('play', {
        'cardId': card.id,
        'targetId': target.$1,
        'district': target.$2.name,
      });
    }
  }

  Map<DealDistrict, List<DealCard>> _parseBoard(dynamic raw) {
    final res = <DealDistrict, List<DealCard>>{};
    if (raw is! Map) return res;
    for (final entry in raw.entries) {
      final d = DealDistrict.values.firstWhere(
        (e) => e.name == entry.key.toString(),
        orElse: () => DealDistrict.amber,
      );
      final list = (entry.value as List?)
              ?.whereType<Map>()
              .map((m) => DealCard.fromJson(m.cast<String, dynamic>()))
              .toList() ??
          [];
      if (list.isNotEmpty) res[d] = list;
    }
    return res;
  }

  Map<DealDistrict, int> _parseUpgrades(dynamic raw) {
    final res = <DealDistrict, int>{};
    if (raw is! Map) return res;
    for (final entry in raw.entries) {
      final d = DealDistrict.values.firstWhere(
        (e) => e.name == entry.key.toString(),
        orElse: () => DealDistrict.amber,
      );
      res[d] = (entry.value as num?)?.toInt() ?? 0;
    }
    return res;
  }

  Future<DealDistrict?> _pickDistrictModal(
      String title, List<DealDistrict> options) {
    return showCupertinoModalPopup<DealDistrict>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: options
            .map((d) => CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(ctx).pop(d),
                  child: Text(kDistricts[d]!.name),
                ))
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<Player?> _pickOpponentModal(String title, String myId) {
    final others = _players.where((p) => p.id != myId).toList();
    return showCupertinoModalPopup<Player>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: others
            .map((p) => CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(ctx).pop(p),
                  child: Text(p.name),
                ))
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<(String, DealCard)?> _pickOpponentPropertyModal({
    required String title,
    required String myId,
    required Map boardsRaw,
    required bool completeOnly,
  }) {
    final choices = <(String, String, DealCard)>[];
    for (final p in _players) {
      if (p.id == myId) continue;
      final b = _parseBoard(boardsRaw[p.id]);
      for (final e in b.entries) {
        final isComplete = e.value.length >= kDistricts[e.key]!.requiredCount;
        if (completeOnly ? isComplete : !isComplete) {
          for (final c in e.value) {
            choices.add((p.id, p.name, c));
          }
        }
      }
    }
    if (choices.isEmpty) return Future.value(null);
    return showCupertinoModalPopup<(String, DealCard)>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: choices
            .map((item) => CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(ctx).pop((item.$1, item.$3)),
                  child: Text('${item.$2}: ${item.$3.title} (\$${item.$3.value}M)'),
                ))
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<DealCard?> _pickOwnPropertyModal(List<DealCard> props) {
    return showCupertinoModalPopup<DealCard>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Give one of your properties:'),
        actions: props
            .map((c) => CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(ctx).pop(c),
                  child: Text('${c.title} (\$${c.value}M)'),
                ))
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<(String, DealDistrict)?> _pickCompleteDistrictModal(
      String myId, Map boardsRaw) {
    final choices = <(String, String, DealDistrict)>[];
    for (final p in _players) {
      if (p.id == myId) continue;
      final b = _parseBoard(boardsRaw[p.id]);
      for (final e in b.entries) {
        if (e.value.length >= kDistricts[e.key]!.requiredCount) {
          choices.add((p.id, p.name, e.key));
        }
      }
    }
    if (choices.isEmpty) return Future.value(null);
    return showCupertinoModalPopup<(String, DealDistrict)>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Steal Complete District:'),
        actions: choices
            .map((item) => CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(ctx).pop((item.$1, item.$3)),
                  child: Text('${item.$2}: ${kDistricts[item.$3]!.name}'),
                ))
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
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
    final playsLeft = (pub['playsLeft'] as num?)?.toInt() ?? 3;
    final doubleArmed = pub['doubleRentArmed'] == true;
    final statusText = pub['status']?.toString() ?? '';
    final winnerId = pub['winnerId']?.toString();
    final pendingMap = (pub['pending'] as Map?)?.cast<String, dynamic>();
    final pending =
        pendingMap != null ? PendingAction.fromJson(pendingMap) : null;
    final banksRaw = (pub['banks'] as Map?) ?? const {};
    final boardsRaw = (pub['boards'] as Map?) ?? const {};
    final upgradesRaw = (pub['upgrades'] as Map?) ?? const {};

    final myHand = ((priv['hand'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => DealCard.fromJson(m.cast<String, dynamic>()))
        .toList();
    final myBank = ((banksRaw[myId] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => DealCard.fromJson(m.cast<String, dynamic>()))
        .toList();
    final myBoard = _parseBoard(boardsRaw[myId]);
    final myBankTotal = myBank.fold<int>(0, (s, c) => s + c.value);

    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final cardBg = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final isResponder = pending != null && pending.responderId == myId;
    final hasBlockCard = myHand.any((c) => c.actionType == 'block');

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Street Deal',
              subtitle: isMyTurn
                  ? 'Your Turn · $playsLeft plays left${doubleArmed ? ' · 2× Rent' : ''}'
                  : '${_players.firstWhere((p) => p.id == turnId, orElse: () => _players.first).name}\'s turn',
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
                  title:
                      '${_players.firstWhere((p) => p.id == winnerId, orElse: () => _players.first).name} Wins Street Deal!',
                  subtitle: 'First to collect 3 complete property districts.',
                  accent: widget.game.accent,
                  players: _players,
                  canReplay: isHost,
                  onReplay:
                      isHost ? () => widget.lanSession.triggerReplay() : null,
                  onExit: () => Navigator.of(context).maybePop(),
                ),
              )
            else ...[
              // Status Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Main Table: Opponents + Your Board + Pending Prompt
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    if (isResponder)
                      _buildPendingCard(
                        pending: pending,
                        myBank: myBank,
                        myBoard: myBoard,
                        hasBlockCard: hasBlockCard,
                        cardBg: cardBg,
                        border: border,
                        primary: primary,
                        secondary: secondary,
                      )
                    else if (pending != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: LokalTheme.blue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: LokalTheme.blue.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const CupertinoActivityIndicator(radius: 9),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Waiting for ${_players.firstWhere((p) => p.id == pending.responderId, orElse: () => _players.first).name} on ${pending.label}…',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (phase == 'discard' && turnId == myId)
                      _buildDiscardCard(
                        myHand: myHand,
                        cardBg: cardBg,
                        border: border,
                        primary: primary,
                      ),
                    for (final p in _players) ...[
                      _buildPlayerTableCard(
                        p: p,
                        isMe: p.id == myId,
                        isTurn: p.id == turnId,
                        bankCards: ((banksRaw[p.id] as List?) ?? const [])
                            .whereType<Map>()
                            .map((m) =>
                                DealCard.fromJson(m.cast<String, dynamic>()))
                            .toList(),
                        board: _parseBoard(boardsRaw[p.id]),
                        upgrades: _parseUpgrades(upgradesRaw[p.id]),
                        isMyTurn: isMyTurn,
                        cardBg: cardBg,
                        border: border,
                        primary: primary,
                        secondary: secondary,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),

              // Your Hand + End Turn
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hand (${myHand.length}) · Bank \$$myBankTotal M',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: secondary,
                      ),
                    ),
                    if (isMyTurn && pending == null)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        color: LokalTheme.blue.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                        onPressed: () => _dispatch('end_turn', {}),
                        child: const Text(
                          'End Turn',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: LokalTheme.blue,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 132,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  itemCount: myHand.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final c = myHand[i];
                    final canPlay =
                        isMyTurn && pending == null && playsLeft > 0;
                    final col = c.kind == DealCardKind.cash
                        ? LokalTheme.green
                        : c.kind == DealCardKind.property
                            ? kDistricts[c.district!]!.color
                            : c.kind == DealCardKind.wild
                                ? LokalTheme.purple
                                : LokalTheme.orange;
                    final subtitle = _cardSubtitle(c);
                    return GestureDetector(
                      onTap: canPlay
                          ? () {
                              if (widget.prefs.hapticsEnabled) {
                                HapticFeedback.selectionClick();
                              }
                              _onHandCardTap(c, pub);
                            }
                          : null,
                      child: Opacity(
                        opacity: canPlay ? 1.0 : 0.55,
                        child: Container(
                          width: 108,
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: col.withValues(alpha: canPlay ? 0.9 : 0.4),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: col.withValues(alpha: 0.22),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(14.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      c.value > 0 ? '\$${c.value}M' : 'WILD',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: col,
                                      ),
                                    ),
                                    Icon(
                                      c.kind == DealCardKind.cash
                                          ? CupertinoIcons.money_dollar_circle
                                          : c.isPropertyLike
                                              ? CupertinoIcons.house_fill
                                              : CupertinoIcons.bolt_fill,
                                      size: 13,
                                      color: col,
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        c.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          color: primary,
                                        ),
                                      ),
                                      Text(
                                        subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: secondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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

  Widget _buildPendingCard({
    required PendingAction pending,
    required List<DealCard> myBank,
    required Map<DealDistrict, List<DealCard>> myBoard,
    required bool hasBlockCard,
    required Color cardBg,
    required Color border,
    required Color primary,
    required Color secondary,
  }) {
    final assets = <DealCard>[
      ...myBank,
      ...myBoard.values.expand((e) => e),
    ];
    final selectedTotal = assets
        .where((c) => _selectedPayIds.contains(c.id))
        .fold<int>(0, (s, c) => s + c.value);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LokalTheme.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LokalTheme.orange),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pending.awaitingActorCounter
                ? 'Blocked! Counter ${pending.label}?'
                : 'Action Against You: ${pending.label}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
          if (!pending.awaitingActorCounter && pending.amount > 0) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Select \$${pending.amount}M from Bank/Board (Selected: \$$selectedTotal M):',
                    style: TextStyle(fontSize: 12.5, color: secondary),
                  ),
                ),
                CupertinoButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  color: LokalTheme.blue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(99),
                  onPressed: () {
                    setState(() {
                      _selectedPayIds.clear();
                      var sum = 0;
                      for (final c in [...myBank, ...myBoard.values.expand((e) => e)]) {
                        if (sum >= pending.amount) break;
                        _selectedPayIds.add(c.id);
                        sum += c.value;
                      }
                    });
                  },
                  child: const Text(
                    'Auto-Pick',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: LokalTheme.blue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: assets.map((c) {
                final sel = _selectedPayIds.contains(c.id);
                return GestureDetector(
                  onTap: () => setState(() {
                    if (sel) {
                      _selectedPayIds.remove(c.id);
                    } else {
                      _selectedPayIds.add(c.id);
                    }
                  }),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: sel
                          ? LokalTheme.blue.withValues(alpha: 0.25)
                          : cardBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: sel ? LokalTheme.blue : border,
                      ),
                    ),
                    child: Text(
                      '${c.title} (\$${c.value}M)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GlassButton.custom(
                  onTap: () {
                    final ids = _selectedPayIds.toList();
                    _selectedPayIds.clear();
                    _dispatch('accept_pending', {'cardIds': ids});
                  },
                  height: 42,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.filled,
                  tintColor: LokalTheme.blue,
                  child: Text(
                    pending.amount > 0 && !pending.awaitingActorCounter
                        ? 'Pay Selected'
                        : 'Accept',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: LokalTheme.blue,
                    ),
                  ),
                ),
              ),
              if (hasBlockCard) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: GlassButton.custom(
                    onTap: () => _dispatch('respond_block', {}),
                    height: 42,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: LokalTheme.red,
                    child: const Text(
                      'Play Block!',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiscardCard({
    required List<DealCard> myHand,
    required Color cardBg,
    required Color border,
    required Color primary,
  }) {
    final need = myHand.length - 7;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LokalTheme.red.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LokalTheme.red),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hand limit is 7! Select $need card(s) to discard:',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: primary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: myHand.map((c) {
              final sel = _selectedDiscardIds.contains(c.id);
              return GestureDetector(
                onTap: () => setState(() {
                  if (sel) {
                    _selectedDiscardIds.remove(c.id);
                  } else {
                    _selectedDiscardIds.add(c.id);
                  }
                }),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color:
                        sel ? LokalTheme.red.withValues(alpha: 0.25) : cardBg,
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: sel ? LokalTheme.red : border),
                  ),
                  child: Text(
                    c.title,
                    style: TextStyle(fontSize: 12, color: primary),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          GlassButton.custom(
            enabled: _selectedDiscardIds.length >= need,
            onTap: _selectedDiscardIds.length >= need
                ? () {
                    final ids = _selectedDiscardIds.toList();
                    _selectedDiscardIds.clear();
                    _dispatch('discard', {'cardIds': ids});
                  }
                : () {},
            width: double.infinity,
            height: 42,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: LokalTheme.red,
            child: const Text(
              'Discard & End Turn',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: CupertinoColors.white),
            ),
          ),
        ],
      ),
    );
  }

  String _cardSubtitle(DealCard c) {
    if (c.kind == DealCardKind.cash) return 'Bank Cash';
    if (c.kind == DealCardKind.property) {
      return kDistricts[c.district!]!.name;
    }
    if (c.kind == DealCardKind.wild) {
      return c.isOmniWild ? 'Any District' : 'Dual Wild';
    }
    return switch (c.actionType) {
      'quick_draw' => 'Draw +2 cards',
      'payday' => 'Collect \$5M',
      'block_party' => '\$2M from all',
      'sneak_grab' => 'Steal property',
      'swap_deal' => 'Swap property',
      'takeover' => 'Steal full set!',
      'block' => 'Cancel action',
      'double_rent' => '2× next rent',
      'cottage' => '+3M set rent',
      'manor' => '+4M set rent',
      'rent_omni' => 'Rent 1 player',
      'rent_dual' => 'Rent all',
      _ => 'Action',
    };
  }

  Widget _buildPlayerTableCard({
    required Player p,
    required bool isMe,
    required bool isTurn,
    required List<DealCard> bankCards,
    required Map<DealDistrict, List<DealCard>> board,
    required Map<DealDistrict, int> upgrades,
    required bool isMyTurn,
    required Color cardBg,
    required Color border,
    required Color primary,
    required Color secondary,
  }) {
    final bankSum = bankCards.fold<int>(0, (s, c) => s + c.value);
    final completeSets = board.entries
        .where((e) => e.value.length >= kDistricts[e.key]!.requiredCount)
        .length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTurn ? widget.game.accent : border,
          width: isTurn ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PlayerAvatar(player: p, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMe ? '${p.name} (You)' : p.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (completeSets >= 2
                          ? LokalTheme.green
                          : LokalTheme.blue)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Bank \$$bankSum M · $completeSets/3 Sets',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: completeSets >= 2 ? LokalTheme.green : primary,
                  ),
                ),
              ),
            ],
          ),
          if (board.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: board.entries.map((e) {
                final meta = kDistricts[e.key]!;
                final count = e.value.length;
                final done = count >= meta.requiredCount;
                final idx = (count - 1).clamp(0, meta.rentSchedule.length - 1);
                final up = upgrades[e.key] ?? 0;
                final rent =
                    meta.rentSchedule[idx] + (up == 1 ? 3 : up == 2 ? 7 : 0);
                final hasWild =
                    e.value.any((c) => c.kind == DealCardKind.wild);
                return GestureDetector(
                  onTap: isMe && isMyTurn && hasWild
                      ? () async {
                          final wilds = e.value
                              .where((c) => c.kind == DealCardKind.wild)
                              .toList();
                          if (wilds.isEmpty) return;
                          final w = wilds.first;
                          final dest = await _pickDistrictModal(
                              'Move ${w.title} to:', w.wildDistricts);
                          if (dest == null) return;
                          _dispatch('move_wild', {
                            'cardId': w.id,
                            'toDistrict': dest.name,
                          });
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: meta.color.withValues(alpha: done ? 0.25 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: meta.color,
                        width: done ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              meta.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$count/${meta.requiredCount}${done ? ' ★' : ''}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: meta.color,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rent \$$rent M${up == 1 ? ' · +Cottage' : up == 2 ? ' · +Manor' : ''}${isMe && isMyTurn && hasWild ? ' · Tap to move Wild' : ''}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
