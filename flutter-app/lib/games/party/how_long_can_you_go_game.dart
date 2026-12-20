import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class HowLongCanYouGoGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession lanSession;

  const HowLongCanYouGoGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    required this.lanSession,
  });

  @override
  State<HowLongCanYouGoGameScreen> createState() =>
      _HowLongCanYouGoGameScreenState();
}

class _HowLongCanYouGoGameScreenState extends State<HowLongCanYouGoGameScreen> {
  final TextEditingController _itemCtrl = TextEditingController();
  late List<Player> _players;
  final List<String> _items = [
    'Choose the Next Game',
    'Snack / Drink of Choice',
    'VIP Seat for Tonight',
    'Skip One Dare / Penalty',
    'Pick the Playlist for 15 Mins',
  ];
  int _startingBalance = 100;
  int _startPrice = 10;
  bool _hostPlays = true;
  bool _everyonePays = false;

  // Phases: setup -> bidding -> item_sold -> end
  String _phase = 'setup';
  int _itemIdx = 0;
  int _currentBid = 10;
  String? _highBidderId;
  int _secondsLeft = 5;
  Timer? _timer;
  Map<String, int> _balances = {};
  Map<String, int> _bidsForCurrentItem = {};
  final List<Map<String, dynamic>> _wonLog = [];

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
      _sync();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _itemCtrl.dispose();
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
    if (isHost) {
      _timer?.cancel();
      for (final p in _players) {
        p.score = 0;
      }
      _wonLog.clear();
      _itemIdx = 0;
      _phase = 'setup';
      _sync();
    }
  }

  void _startAuction() {
    if (_items.isEmpty) return;
    _balances = {for (final p in _players) p.id: _startingBalance};
    _wonLog.clear();
    _itemIdx = 0;
    _startItem();
  }

  void _startItem() {
    _timer?.cancel();
    _currentBid = _startPrice;
    _highBidderId = null;
    _bidsForCurrentItem = {};
    _secondsLeft = 5;
    _phase = 'bidding';
    _sync();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != 'bidding') return;
      if (_secondsLeft > 1) {
        _secondsLeft--;
        _sync();
      } else {
        _secondsLeft = 0;
        _timer?.cancel();
        _closeItem();
      }
    });
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    if (action == 'bid' && _phase == 'bidding') {
      if (pid == widget.lanSession.hostPlayerId && !_hostPlays) return;
      final increment = (payload['inc'] as num?)?.toInt() ?? 5;
      final nextBid = _highBidderId == null ? _startPrice : _currentBid + increment;
      final bal = _balances[pid] ?? 0;
      if (nextBid > bal || pid == _highBidderId) return;
      _currentBid = nextBid;
      _highBidderId = pid;
      _bidsForCurrentItem[pid] = nextBid;
      _secondsLeft = 5; // Every new bid resets the 5s timer!
      if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
      _sync();
    }
  }

  void _closeItem() {
    final itemName = _items[_itemIdx];
    if (_highBidderId != null) {
      if (_everyonePays) {
        for (final e in _bidsForCurrentItem.entries) {
          _balances[e.key] = ((_balances[e.key] ?? 0) - e.value).clamp(0, 99999);
        }
      } else {
        _balances[_highBidderId!] =
            ((_balances[_highBidderId!] ?? 0) - _currentBid).clamp(0, 99999);
      }
      final idx = _players.indexWhere((p) => p.id == _highBidderId);
      if (idx >= 0) _players[idx].score += 1;
      final winnerName = idx >= 0 ? _players[idx].name : 'Player';
      _wonLog.add({
        'item': itemName,
        'winner': winnerName,
        'price': _currentBid,
      });
    } else {
      _wonLog.add({
        'item': itemName,
        'winner': 'No Bids (Passed)',
        'price': 0,
      });
    }
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    _phase = 'item_sold';
    _sync();
  }

  void _nextItem() {
    if (_itemIdx + 1 >= _items.length) {
      _phase = 'end';
      _sync();
    } else {
      _itemIdx++;
      _startItem();
    }
  }

  void _sync() {
    if (!isHost) return;
    widget.lanSession.pushState(
      {
        'phase': _phase,
        'itemIdx': _itemIdx,
        'itemCount': _items.length,
        'itemName': _items.isNotEmpty && _itemIdx < _items.length
            ? _items[_itemIdx]
            : '',
        'currentBid': _currentBid,
        'highBidderId': _highBidderId ?? '',
        'secondsLeft': _secondsLeft,
        'balances': _balances,
        'hostPlays': _hostPlays,
        'everyonePays': _everyonePays,
        'wonLog': _wonLog,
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
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);

    final pub = !isHost ? widget.lanSession.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'setup') : _phase;
    final itemIdx =
        pub != null ? ((pub['itemIdx'] as num?)?.toInt() ?? _itemIdx) : _itemIdx;
    final itemCount = pub != null
        ? ((pub['itemCount'] as num?)?.toInt() ?? _items.length)
        : _items.length;
    final itemName = pub != null
        ? (pub['itemName']?.toString() ?? '')
        : (_items.isNotEmpty ? _items[_itemIdx] : '');
    final currentBid = pub != null
        ? ((pub['currentBid'] as num?)?.toInt() ?? _currentBid)
        : _currentBid;
    final highBidderId = pub != null
        ? (pub['highBidderId']?.toString() ?? '')
        : (_highBidderId ?? '');
    final secs = pub != null
        ? ((pub['secondsLeft'] as num?)?.toInt() ?? _secondsLeft)
        : _secondsLeft;
    final balances = pub != null
        ? ((pub['balances'] as Map?)?.cast<String, dynamic>() ?? {})
        : _balances;
    final hostPlays = pub != null ? (pub['hostPlays'] != false) : _hostPlays;
    final everyonePays =
        pub != null ? (pub['everyonePays'] == true) : _everyonePays;
    final wonLog = pub != null
        ? ((pub['wonLog'] as List?)
                ?.whereType<Map>()
                .map((e) => e.cast<String, dynamic>())
                .toList() ??
            [])
        : _wonLog;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'How Long Can You Go',
              subtitle: 'Item ${itemIdx + 1} of $itemCount · Live Auction',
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
                'end' => _buildEnd(primary, secondary, wonLog),
                'item_sold' =>
                  _buildSold(primary, secondary, card, wonLog.lastOrNull),
                'bidding' => _buildBidding(
                    primary,
                    secondary,
                    card,
                    border,
                    itemName,
                    currentBid,
                    highBidderId,
                    secs,
                    balances,
                    hostPlays,
                    everyonePays),
                _ => _buildSetup(primary, secondary, chip),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetup(Color primary, Color secondary, Color chip) {
    if (!isHost) {
      return Center(
        child: Text(
          'Host is setting up the auction items & balances…',
          style: TextStyle(fontSize: 15, color: secondary),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Text('STARTING BALANCE: \$$_startingBalance',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: secondary)),
        CupertinoSlider(
          value: _startingBalance.toDouble(),
          min: 50,
          max: 500,
          divisions: 9,
          activeColor: widget.game.accent,
          onChanged: (v) => setState(() => _startingBalance = v.round()),
        ),
        const SizedBox(height: 8),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            GlassListTile(
              title: Text('Host Plays Too', style: TextStyle(color: primary)),
              trailing: GlassSwitch(
                value: _hostPlays,
                onChanged: (v) => setState(() => _hostPlays = v),
              ),
            ),
            GlassListTile(
              title: Text('Everyone Who Bid Pays',
                  style: TextStyle(color: primary)),
              subtitle: Text('Harsh mode (default: only winner pays)',
                  style: TextStyle(fontSize: 12, color: secondary)),
              trailing: GlassSwitch(
                value: _everyonePays,
                onChanged: (v) => setState(() => _everyonePays = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('AUCTION ITEMS (${_items.length})',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: secondary)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: CupertinoTextField(
                controller: _itemCtrl,
                placeholder: 'Add prize or fun item…',
                style: TextStyle(color: primary),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GlassButton.custom(
              onTap: () {
                final t = _itemCtrl.text.trim();
                if (t.isEmpty) return;
                setState(() {
                  _items.add(t);
                  _itemCtrl.clear();
                });
              },
              width: 70,
              height: 40,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text('Add',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _items.length; i++)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_items[i], style: TextStyle(color: primary)),
                    if (_items.length > 1) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => setState(() => _items.removeAt(i)),
                        child: Icon(CupertinoIcons.xmark_circle_fill,
                            size: 16, color: secondary),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        GlassButton.custom(
          onTap: _startAuction,
          width: double.infinity,
          height: 52,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: widget.game.accent,
          child: const Text('Open Auction!',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white)),
        ),
      ],
    );
  }

  Widget _buildBidding(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    String itemName,
    int currentBid,
    String highBidderId,
    int secs,
    Map<String, dynamic> balances,
    bool hostPlays,
    bool everyonePays,
  ) {
    final myBal = (balances[widget.prefs.deviceId] as num?)?.toInt() ?? 0;
    final canHostBid = !isHost || hostPlays;
    final isHighBidder = highBidderId == widget.prefs.deviceId;
    final highBidder = highBidderId.isEmpty
        ? null
        : _players.firstWhere((p) => p.id == highBidderId,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: widget.game.accent.withValues(alpha: 0.45)),
                ),
                child: Column(
                  children: [
                    Text(
                      '${secs}s',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: secs <= 2 ? LokalTheme.red : widget.game.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      itemName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: primary),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      highBidder == null
                          ? 'Starting Bid: \$$_startPrice'
                          : 'Highest Bid: \$$currentBid (${highBidder.name})',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color:
                            highBidder == null ? secondary : LokalTheme.green,
                      ),
                    ),
                    if (everyonePays)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('Harsh Mode: Everyone who bids pays!',
                            style: TextStyle(
                                fontSize: 12, color: LokalTheme.orange)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Your Balance: \$$myBal',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: primary),
              ),
              const SizedBox(height: 12),
              if (canHostBid)
                Row(
                  children: [
                    for (final inc in [5, 10])
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: inc == 5 ? 10 : 0),
                          child: GlassButton.custom(
                            enabled: !isHighBidder &&
                                (highBidder == null
                                        ? _startPrice
                                        : currentBid + inc) <=
                                    myBal,
                            onTap: () {
                              if (isHost) {
                                _onClientAction(widget.prefs.deviceId, 'bid',
                                    {'inc': inc});
                              } else {
                                widget.lanSession
                                    .sendAction('bid', {'inc': inc});
                              }
                            },
                            height: 52,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: widget.game.accent,
                            child: Text(
                              highBidder == null
                                  ? 'Bid \$$_startPrice'
                                  : 'Raise +\$$inc (\$${currentBid + inc})',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: CupertinoColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                )
              else
                Text(
                  'Host Spectating Mode',
                  style: TextStyle(fontSize: 14, color: secondary),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSold(
    Color primary,
    Color secondary,
    Color card,
    Map<String, dynamic>? last,
  ) {
    final item = last?['item']?.toString() ?? '';
    final winner = last?['winner']?.toString() ?? '';
    final price = (last?['price'] as num?)?.toInt() ?? 0;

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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Text('SOLD!',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: widget.game.accent)),
                    const SizedBox(height: 8),
                    Text(item,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: primary)),
                    const SizedBox(height: 8),
                    Text(
                      price > 0 ? 'Won by $winner for \$$price' : winner,
                      style: TextStyle(fontSize: 15, color: secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (isHost)
                GlassButton.custom(
                  onTap: _nextItem,
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: Text(
                    _itemIdx + 1 >= _items.length
                        ? 'Final Auction Results'
                        : 'Next Item',
                    style: const TextStyle(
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

  Widget _buildEnd(
    Color primary,
    Color secondary,
    List<Map<String, dynamic>> wonLog,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Text('AUCTION RESULTS',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: secondary)),
        const SizedBox(height: 10),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (final entry in wonLog)
              GlassListTile(
                title: Text(entry['item']?.toString() ?? '',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, color: primary)),
                subtitle: Text(entry['winner']?.toString() ?? '',
                    style: TextStyle(fontSize: 12.5, color: secondary)),
                trailing: Text(
                  (entry['price'] as num?) == 0
                      ? 'Passed'
                      : '\$${entry['price']}',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: widget.game.accent),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (isHost)
          GlassButton.custom(
            onTap: () => widget.lanSession.triggerReplay(),
            width: double.infinity,
            height: 50,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: const Text('New Auction',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: CupertinoColors.white)),
          ),
        const SizedBox(height: 10),
        GlassButton.custom(
          onTap: () async {
            await widget.lanSession.leaveOrClose();
            if (mounted) Navigator.of(context).pop();
          },
          width: double.infinity,
          height: 48,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.filled,
          tintColor: LokalTheme.red,
          child: Text(isHost ? 'Close Room' : 'Leave Room',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: LokalTheme.red)),
        ),
      ],
    );
  }
}
