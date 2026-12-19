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
  late BudgetTheme _theme;
  String _phase = 'pick'; // pick, vote, result
  int _passIdx = 0;
  final Set<int> _currentSelected = {};
  Map<String, List<int>> _picksByPlayer = {};
  Map<String, String> _votes = {};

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
      final tIdx = (widget.lanSession!.publicState['themeIdx'] as num?)?.toInt() ?? 0;
      _theme = BudgetData.themes[tIdx % BudgetData.themes.length];
      setState(() => _players = widget.lanSession!.players);
    }
  }

  void _onReplay() {
    if (isHost) _newRound();
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (action == 'submit_bag' && _phase == 'pick') {
      final indices = (payload['items'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [];
      _picksByPlayer[pid] = indices;
      if (_picksByPlayer.length >= _players.length) {
        _phase = 'vote';
      }
      _syncLan();
    } else if (action == 'vote' && _phase == 'vote') {
      _votes[pid] = payload['targetId']?.toString() ?? '';
      if (_votes.length >= _players.length) {
        _tally();
      } else {
        _syncLan();
      }
    }
  }

  void _newRound() {
    _theme = BudgetData.themes[_rng.nextInt(BudgetData.themes.length)];
    _picksByPlayer = {};
    _votes = {};
    _currentSelected.clear();
    _passIdx = 0;
    _phase = 'pick';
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
        'submittedCount': _picksByPlayer.length,
        'picksByPlayer': _phase != 'pick' ? _picksByPlayer : <String, dynamic>{},
        'votes': _votes,
      },
      updatedPlayers: _players,
    );
  }

  int get _spent =>
      _currentSelected.fold<int>(0, (sum, idx) => sum + _theme.items[idx].price);

  void _toggleItem(int idx) {
    final price = _theme.items[idx].price;
    setState(() {
      if (_currentSelected.contains(idx)) {
        _currentSelected.remove(idx);
      } else if (_spent + price <= 20) {
        _currentSelected.add(idx);
      }
    });
  }

  void _submitCurrent() {
    if (isLan) {
      final list = _currentSelected.toList();
      if (isHost) {
        _onClientAction(widget.prefs.deviceId, 'submit_bag', {'items': list});
        setState(() {});
      } else {
        widget.lanSession!.sendAction('submit_bag', {'items': list});
        setState(() => _picksByPlayer[widget.prefs.deviceId] = list);
      }
    } else {
      _picksByPlayer[_players[_passIdx].id] = _currentSelected.toList();
      _currentSelected.clear();
      if (_passIdx + 1 < _players.length) {
        setState(() => _passIdx++);
      } else {
        setState(() => _phase = 'vote');
      }
    }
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
    final phase = pub != null ? (pub['phase']?.toString() ?? 'pick') : _phase;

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
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: switch (phase) {
                'pick' => _buildPick(primary, secondary, card, border, pub),
                'vote' => _buildVote(primary, secondary, card, border, pub),
                _ => _buildResult(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPick(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final alreadySubmitted = isLan && _picksByPlayer.containsKey(widget.prefs.deviceId);
    final subCount = pub != null
        ? ((pub['submittedCount'] as num?)?.toInt() ?? 0)
        : _picksByPlayer.length;

    if (alreadySubmitted) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Loadout locked in!\nWaiting for others ($subCount/${_players.length})…',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: secondary),
          ),
        ),
      );
    }

    final remaining = 20 - _spent;
    final currentName = isLan ? widget.prefs.playerName : _players[_passIdx].name;

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$currentName’s Cart',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primary)),
                    Text(_theme.subtitle,
                        style: TextStyle(fontSize: 12.5, color: secondary)),
                  ],
                ),
              ),
              Text(
                '\$$remaining left',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: remaining == 0 ? LokalTheme.orange : widget.game.accent,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _theme.items.length,
            itemBuilder: (ctx, i) {
              final item = _theme.items[i];
              final sel = _currentSelected.contains(i);
              final affordable = sel || (_spent + item.price <= 20);
              return GestureDetector(
                onTap: affordable ? () => _toggleItem(i) : null,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: sel ? widget.game.accent.withValues(alpha: 0.16) : card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: sel ? widget.game.accent : border,
                      width: sel ? 1.3 : 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: widget.game.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '\$${item.price}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: widget.game.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: affordable ? primary : secondary,
                              ),
                            ),
                            Text(item.note,
                                style: TextStyle(fontSize: 12, color: secondary)),
                          ],
                        ),
                      ),
                      Icon(
                        sel
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.plus_circle,
                        color: sel ? widget.game.accent : secondary,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: GlassButton.custom(
            enabled: _currentSelected.isNotEmpty,
            onTap: _currentSelected.isNotEmpty ? _submitCurrent : () {},
            width: double.infinity,
            height: 50,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: widget.game.accent,
            child: Text(
              isLan || _passIdx + 1 >= _players.length
                  ? 'Lock In (\$$_spent / \$20)'
                  : 'Lock In & Pass (\$$_spent / \$20)',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: CupertinoColors.white),
            ),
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

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Tap the player with the BEST \$20 loadout:',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: primary)),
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
                if (isLan) {
                  if (isHost) {
                    _onClientAction(widget.prefs.deviceId, 'vote', {'targetId': p.id});
                  } else {
                    widget.lanSession!.sendAction('vote', {'targetId': p.id});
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
                                  fontSize: 16, fontWeight: FontWeight.w700, color: primary)),
                          const SizedBox(height: 4),
                          Text(names.isEmpty ? 'No items' : names,
                              style: TextStyle(fontSize: 13, color: secondary)),
                        ],
                      ),
                    ),
                    Icon(CupertinoIcons.hand_thumbsup_fill, color: widget.game.accent),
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
