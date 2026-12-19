import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_budget.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class TwentyChallengeGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const TwentyChallengeGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<TwentyChallengeGameScreen> createState() =>
      _TwentyChallengeGameScreenState();
}

class _TwentyChallengeGameScreenState extends State<TwentyChallengeGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  BudgetTheme _theme = BudgetData.themes.first;
  String _phase = 'auction'; // auction, vote, result
  List<int> _auctionItemIndices = [];
  int _itemIndex = 0;
  Map<String, List<int>> _picksByPlayer = {};
  Map<String, int> _budgetsByPlayer = {};
  Map<String, String> _votes = {};
  String? _selectedWinnerId;
  int _bidAmount = 1;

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
      final tIdx =
          (widget.lanSession!.publicState['themeIdx'] as num?)?.toInt() ?? 0;
      _theme = BudgetData.themes[tIdx % BudgetData.themes.length];
      final itemIndices = widget.lanSession!.publicState['itemIndices'];
      if (itemIndices is List) {
        _auctionItemIndices =
            itemIndices.map((e) => (e as num).toInt()).toList();
      }
      _itemIndex =
          (widget.lanSession!.publicState['itemIndex'] as num?)?.toInt() ?? 0;
      final budgets = widget.lanSession!.publicState['budgetsByPlayer'];
      if (budgets is Map) {
        _budgetsByPlayer = budgets.map(
          (key, value) => MapEntry(key.toString(), (value as num).toInt()),
        );
      }
      final votes = widget.lanSession!.publicState['votes'];
      if (votes is Map) {
        _votes = votes.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      }
      setState(() => _players = widget.lanSession!.players);
    }
  }

  void _onReplay() {
    if (isHost) _newRound();
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    final targetId = payload['targetId']?.toString() ?? '';
    if (action == 'vote' &&
        _phase == 'vote' &&
        _players.any((p) => p.id == pid) &&
        !_votes.containsKey(pid) &&
        _players.any((p) => p.id == targetId)) {
      _votes[pid] = targetId;
      if (_votes.length >= _players.length) {
        _tally();
      } else {
        _syncLan();
      }
      if (mounted) setState(() {});
    }
  }

  void _newRound() {
    _theme = BudgetData.themes[_rng.nextInt(BudgetData.themes.length)];
    _auctionItemIndices = List<int>.generate(_theme.items.length, (i) => i)
      ..shuffle(_rng);
    _auctionItemIndices = _auctionItemIndices.take(10).toList();
    _itemIndex = 0;
    _picksByPlayer = {};
    _budgetsByPlayer = {for (final p in _players) p.id: 20};
    _votes = {};
    _selectedWinnerId = _players.first.id;
    _bidAmount = 1;
    _phase = 'auction';
    if (isLan) {
      _syncLan();
    } else {
      setState(() {});
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final themeIdx = BudgetData.themes.indexOf(_theme);
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'themeIdx': themeIdx,
        'itemIndices': _auctionItemIndices,
        'itemIndex': _itemIndex,
        'picksByPlayer': _picksByPlayer,
        'budgetsByPlayer': _budgetsByPlayer,
        'votes': _votes,
      },
      updatedPlayers: _players,
    );
  }

  void _selectWinner(String playerId) {
    final budget = _budgetsByPlayer[playerId] ?? 0;
    if (budget <= 0) return;
    setState(() {
      _selectedWinnerId = playerId;
      _bidAmount = 1;
    });
  }

  void _advanceAuction() {
    _itemIndex++;
    if (_itemIndex >= _auctionItemIndices.length) {
      _phase = 'vote';
    } else if (_selectedWinnerId != null &&
        (_budgetsByPlayer[_selectedWinnerId] ?? 0) <= 0) {
      final eligiblePlayers =
          _players.where((p) => (_budgetsByPlayer[p.id] ?? 0) > 0).toList();
      _selectedWinnerId =
          eligiblePlayers.isEmpty ? null : eligiblePlayers.first.id;
      _bidAmount = 1;
    }
    _syncLan();
    setState(() {});
  }

  void _sellItem() {
    final winnerId = _selectedWinnerId;
    if (!isHost ||
        _phase != 'auction' ||
        winnerId == null ||
        _auctionItemIndices.length <= _itemIndex) {
      return;
    }
    final budget = _budgetsByPlayer[winnerId] ?? 0;
    if (_bidAmount < 1 || _bidAmount > budget) return;
    _picksByPlayer.putIfAbsent(winnerId, () => []);
    _picksByPlayer[winnerId]!.add(_auctionItemIndices[_itemIndex]);
    _budgetsByPlayer[winnerId] = budget - _bidAmount;
    _advanceAuction();
  }

  void _skipItem() {
    if (!isHost || _phase != 'auction') return;
    _advanceAuction();
  }

  void _tally() {
    final counts = <String, int>{};
    for (final v in _votes.values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    String? winId;
    var best = -1;
    for (final e in counts.entries) {
      if (e.value > best) {
        best = e.value;
        winId = e.key;
      }
    }
    if (winId != null) {
      _players.firstWhere((p) => p.id == winId).score += 2;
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

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase =
        pub != null ? (pub['phase']?.toString() ?? 'auction') : _phase;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: r'$20 Challenge',
              subtitle: _theme.title,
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
                'auction' =>
                  _buildAuction(primary, secondary, card, border, pub),
                'vote' => _buildVote(primary, secondary, card, border, pub),
                _ => _buildResult(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuction(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final rawIndices = pub?['itemIndices'];
    final itemIndices = rawIndices is List
        ? rawIndices.map((e) => (e as num).toInt()).toList()
        : _auctionItemIndices;
    final itemIndex = (pub?['itemIndex'] as num?)?.toInt() ?? _itemIndex;
    if (itemIndex >= itemIndices.length) {
      return Center(
        child: Text(
          'Auction complete. Preparing the vote…',
          style: TextStyle(color: secondary),
        ),
      );
    }

    final item = _theme.items[itemIndices[itemIndex]];
    final rawBudgets = pub?['budgetsByPlayer'];
    final budgets = rawBudgets is Map
        ? rawBudgets.cast<String, dynamic>()
        : _budgetsByPlayer.cast<String, dynamic>();
    int budgetFor(Player player) => (budgets[player.id] as num?)?.toInt() ?? 0;
    final selectedWinnerIndex = _selectedWinnerId == null
        ? -1
        : _players.indexWhere((p) => p.id == _selectedWinnerId);
    final selectedWinner =
        selectedWinnerIndex < 0 ? null : _players[selectedWinnerIndex];
    final selectedBudget =
        selectedWinner == null ? 0 : budgetFor(selectedWinner);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ITEM ${itemIndex + 1} OF ${itemIndices.length}',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: widget.game.accent)),
                    const SizedBox(height: 4),
                    Text(_theme.title,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: primary)),
                  ],
                ),
              ),
              Text('\$20 each',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: widget.game.accent)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Text(item.name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: primary)),
                    const SizedBox(height: 8),
                    Text(item.note,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: secondary)),
                    const SizedBox(height: 12),
                    Text('Call bids aloud, then record the winning bid.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: secondary)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('WHO BOUGHT IT?',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: secondary)),
              const SizedBox(height: 8),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                margin: EdgeInsets.zero,
                children: [
                  for (final player in _players)
                    GlassListTile(
                      onTap: isHost && budgetFor(player) > 0
                          ? () => _selectWinner(player.id)
                          : null,
                      leading: PlayerAvatar(player: player, size: 34),
                      title: Text(player.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: primary)),
                      subtitle: Text('Budget remaining: \$${budgetFor(player)}',
                          style: TextStyle(fontSize: 12, color: secondary)),
                      trailing: Icon(
                        isHost && player.id == _selectedWinnerId
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.circle,
                        color: isHost && player.id == _selectedWinnerId
                            ? widget.game.accent
                            : secondary,
                      ),
                    ),
                ],
              ),
              if (!isHost) ...[
                const SizedBox(height: 10),
                Text('Call your bids aloud; the host records each sale.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: secondary)),
              ],
              if (isHost && selectedWinner != null) ...[
                const SizedBox(height: 14),
                Text('Winning bid: \$$_bidAmount',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: primary)),
                if (selectedBudget > 1)
                  GlassSlider(
                    value: _bidAmount.clamp(1, selectedBudget).toDouble(),
                    min: 1,
                    max: selectedBudget.toDouble(),
                    divisions: selectedBudget - 1,
                    onChanged: (value) =>
                        setState(() => _bidAmount = value.round()),
                  ),
              ],
            ],
          ),
        ),
        if (isHost)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: GlassButton.custom(
                    onTap: _skipItem,
                    height: 50,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.filled,
                    tintColor: secondary,
                    child: const Text('No Sale',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassButton.custom(
                    enabled: selectedWinner != null && selectedBudget > 0,
                    onTap: _sellItem,
                    height: 50,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: widget.game.accent,
                    child: const Text('Sell Item',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildVote(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final picksMap = pub != null
        ? ((pub['picksByPlayer'] as Map?)?.cast<String, dynamic>() ?? {})
        : _picksByPlayer;
    final budgets = pub != null && pub['budgetsByPlayer'] is Map
        ? (pub['budgetsByPlayer'] as Map).cast<String, dynamic>()
        : _budgetsByPlayer.cast<String, dynamic>();
    final hasVoted = isLan && _votes.containsKey(widget.prefs.deviceId);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Tap the player with the BEST \$20 loadout:',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: primary)),
        const SizedBox(height: 12),
        for (final p in _players) ...[
          Builder(builder: (_) {
            final raw = picksMap[p.id];
            final indices = (raw is List)
                ? raw.map((e) => (e as num).toInt()).toList()
                : <int>[];
            final names = indices.map((i) => _theme.items[i].name).join(' · ');
            return GestureDetector(
              onTap: () {
                if (hasVoted) return;
                if (isLan) {
                  if (isHost) {
                    _onClientAction(
                        widget.prefs.deviceId, 'vote', {'targetId': p.id});
                  } else {
                    widget.lanSession!.sendAction('vote', {'targetId': p.id});
                    setState(() => _votes[widget.prefs.deviceId] = p.id);
                  }
                } else {
                  _votes['group'] = p.id;
                  _tally();
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    PlayerAvatar(player: p, size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: primary)),
                          const SizedBox(height: 4),
                          Text(
                              '${names.isEmpty ? "No items" : names}\n\$${(budgets[p.id] as num?)?.toInt() ?? 0} left',
                              style: TextStyle(fontSize: 13, color: secondary)),
                        ],
                      ),
                    ),
                    Icon(CupertinoIcons.hand_thumbsup_fill,
                        color: widget.game.accent),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildResult() {
    return GameEndView(
      title: 'Best \$20 Loadout!',
      subtitle: 'Points awarded to the crowd favorite.',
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
