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

class SecretSuitcaseGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const SecretSuitcaseGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<SecretSuitcaseGameScreen> createState() =>
      _SecretSuitcaseGameScreenState();
}

class _SecretSuitcaseGameScreenState extends State<SecretSuitcaseGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _activeIdx = 0;
  int _round = 1;
  final int _maxRounds = 6;
  late SuitcaseItem _realItem;
  String? _claimedName;
  String _phase = 'peek'; // peek, challenge, outcome, end
  String _outcomeText = '';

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
        _dealSuitcase();
      }
    } else {
      _dealSuitcase();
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
    if (mounted && !isHost)
      setState(() => _players = widget.lanSession!.players);
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
      }
      _round = 1;
      _activeIdx = 0;
      _dealSuitcase();
    }
  }

  void _onClientAction(
      String pid, String action, Map<String, dynamic> payload) {
    final activeId = _players[_activeIdx].id;
    final targetId = _players[(_activeIdx + 1) % _players.length].id;
    if (action == 'claim' && pid == activeId && _phase == 'peek') {
      _claimedName = payload['claimed']?.toString() ?? _realItem.name;
      _phase = 'challenge';
      _syncLan();
    } else if (action == 'respond' &&
        pid == targetId &&
        _phase == 'challenge') {
      _resolve(payload['open'] == true);
    }
  }

  void _dealSuitcase() {
    _realItem =
        BudgetData.suitcaseItems[_rng.nextInt(BudgetData.suitcaseItems.length)];
    _claimedName = null;
    _outcomeText = '';
    _phase = 'peek';
    if (isLan) {
      _syncLan();
    } else {
      setState(() {});
    }
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    final activeId = _players[_activeIdx].id;
    final priv = <String, Map<String, dynamic>>{
      activeId: {
        'itemName': _realItem.name,
        'itemValue': _realItem.value,
        'contraband': _realItem.isContraband,
      },
    };
    widget.lanSession!.pushState(
      {
        'phase': _phase,
        'round': _round,
        'activeIdx': _activeIdx,
        'claimedName': _claimedName ?? '',
        'outcomeText': _outcomeText,
      },
      privateByPlayerId: priv,
      hostPrivateState: priv[widget.prefs.deviceId],
      updatedPlayers: _players,
    );
  }

  void _resolve(bool opened) {
    final packer = _players[_activeIdx];
    final inspector = _players[(_activeIdx + 1) % _players.length];
    final wasTruth = _claimedName == _realItem.name && !_realItem.isContraband;

    if (!opened) {
      packer.score += 1;
      inspector.score += 1;
      _outcomeText = '${inspector.name} TRUSTED the suitcase! +1 pt each.';
    } else if (wasTruth) {
      packer.score += 2;
      _outcomeText =
          '${inspector.name} opened it — it REALLY was ${_realItem.name}! ${packer.name} gets +2 pts.';
    } else {
      inspector.score += 2;
      _outcomeText =
          'BLUFF CAUGHT! Inside was ${_realItem.name}${_realItem.isContraband ? " (Contraband!)" : ""}! ${inspector.name} gets +2 pts.';
    }
    _phase = 'outcome';
    if (isLan) _syncLan();
    setState(() {});
  }

  void _nextTurn() {
    if (_round >= _maxRounds) {
      _phase = 'end';
      if (isLan) _syncLan();
      setState(() {});
      return;
    }
    _round++;
    _activeIdx = (_activeIdx + 1) % _players.length;
    _dealSuitcase();
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final phase = pub != null ? (pub['phase']?.toString() ?? 'peek') : _phase;
    final activeIdx =
        pub != null ? ((pub['activeIdx'] as num?)?.toInt() ?? 0) : _activeIdx;
    final packer = _players[activeIdx % _players.length];
    final inspector = _players[(activeIdx + 1) % _players.length];
    final round = pub != null ? ((pub['round'] as num?)?.toInt() ?? 1) : _round;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Secret Suitcase',
              subtitle: 'Round $round of $_maxRounds',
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
                'peek' => _buildPeek(primary, secondary, card, border, packer),
                'challenge' => _buildChallenge(
                    primary, secondary, card, border, packer, inspector, pub),
                'outcome' =>
                  _buildOutcome(primary, secondary, card, border, pub),
                _ => GameEndView(
                    title: 'Suitcase Master!',
                    subtitle: 'Sharpest bluffer and inspector wins.',
                    accent: widget.game.accent,
                    players: _players,
                    canReplay: isHost,
                    onReplay: () {
                      if (isLan) {
                        widget.lanSession!.triggerReplay();
                      } else {
                        _onReplay();
                      }
                    },
                    onExit: () async {
                      if (isLan) await widget.lanSession!.leaveOrClose();
                      if (mounted) Navigator.of(context).pop();
                    },
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeek(
      Color primary, Color secondary, Color card, Color border, Player packer) {
    final isMine = !isLan || packer.id == widget.prefs.deviceId;
    if (!isMine) {
      return Center(
        child: Text('${packer.name} is packing & declaring their suitcase…',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: secondary)),
      );
    }

    final itemName = isLan
        ? (widget.lanSession!.privateState['itemName']?.toString() ?? '')
        : _realItem.name;
    final isContra = isLan
        ? (widget.lanSession!.privateState['contraband'] == true)
        : _realItem.isContraband;
    final bluffOptions =
        BudgetData.suitcaseItems.where((x) => !x.isContraband).take(3).toList();

    Widget claimPicker = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          isContra ? '$itemName (CONTRABAND!)' : itemName,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: isContra ? LokalTheme.red : widget.game.accent,
          ),
        ),
        const SizedBox(height: 12),
        Text('Declare what you packed (Truth or Bluff):',
            style: TextStyle(fontSize: 13.5, color: secondary)),
        const SizedBox(height: 12),
        if (!isContra) ...[
          GlassButton.custom(
            onTap: () => _submitClaim(itemName),
            width: double.infinity,
            height: 46,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.prominent,
            tintColor: LokalTheme.green,
            child: Text('Tell Truth: "$itemName"',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: CupertinoColors.white)),
          ),
          const SizedBox(height: 8),
        ],
        for (final opt
            in bluffOptions.where((o) => o.name != itemName).take(2)) ...[
          GlassButton.custom(
            onTap: () => _submitClaim(opt.name),
            width: double.infinity,
            height: 44,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.filled,
            tintColor: widget.game.accent,
            child: Text('Bluff: "${opt.name}"',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: widget.game.accent)),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: border),
            ),
            child: claimPicker,
          ),
        ),
      ),
    );
  }

  void _submitClaim(String claim) {
    if (isLan && !isHost) {
      widget.lanSession!.sendAction('claim', {'claimed': claim});
    } else {
      _claimedName = claim;
      _phase = 'challenge';
      if (isLan) _syncLan();
      setState(() {});
    }
  }

  Widget _buildChallenge(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Player packer,
    Player inspector,
    Map<String, dynamic>? pub,
  ) {
    final claimed = pub != null
        ? pub['claimedName']?.toString() ?? ''
        : (_claimedName ?? '');
    final canAct = !isLan || inspector.id == widget.prefs.deviceId;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PlayerAvatar(player: packer, size: 58),
          const SizedBox(height: 12),
          Text('${packer.name} hands the suitcase to ${inspector.name}:',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: secondary)),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(24),
              border:
                  Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
            ),
            child: Text(
              '"Inside is a $claimed."',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w700, color: primary),
            ),
          ),
          const SizedBox(height: 24),
          if (canAct)
            Row(
              children: [
                Expanded(
                  child: GlassButton.custom(
                    onTap: () {
                      if (isLan && !isHost) {
                        widget.lanSession!
                            .sendAction('respond', {'open': false});
                      } else {
                        _resolve(false);
                      }
                    },
                    height: 52,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.filled,
                    tintColor: LokalTheme.green,
                    child: const Text('Trust (+1)',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: LokalTheme.green)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassButton.custom(
                    onTap: () {
                      if (isLan && !isHost) {
                        widget.lanSession!
                            .sendAction('respond', {'open': true});
                      } else {
                        _resolve(true);
                      }
                    },
                    height: 52,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: LokalTheme.red,
                    child: const Text('Open It!',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white)),
                  ),
                ),
              ],
            )
          else
            Text('Waiting for ${inspector.name} to Trust or Open…',
                style: TextStyle(fontSize: 14, color: secondary)),
        ],
      ),
    );
  }

  Widget _buildOutcome(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Map<String, dynamic>? pub,
  ) {
    final text =
        pub != null ? pub['outcomeText']?.toString() ?? '' : _outcomeText;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: border),
            ),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 20,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: primary),
            ),
          ),
          const SizedBox(height: 24),
          if (isHost)
            GlassButton.custom(
              onTap: _nextTurn,
              width: double.infinity,
              height: 52,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: widget.game.accent,
              child: const Text('Next Suitcase',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white)),
            ),
        ],
      ),
    );
  }
}
