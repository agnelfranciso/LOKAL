import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../models/player.dart';
import '../theme/lokal_theme.dart';
import '../widgets/lokal_widgets.dart';

class PassPlaySetupScreen extends StatefulWidget {
  final GameInfo game;
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;

  const PassPlaySetupScreen({
    super.key,
    required this.game,
    required this.prefs,
    required this.onUpdatePrefs,
  });

  @override
  State<PassPlaySetupScreen> createState() => _PassPlaySetupScreenState();
}

class _PassPlaySetupScreenState extends State<PassPlaySetupScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  late List<Player> _players;
  bool _playerListPromptDismissed = false;

  @override
  void initState() {
    super.initState();
    // Start cleanly with only the current user — no pre-filled fake players.
    _players = [
      Player(
        id: 'p_1',
        name: widget.prefs.playerName,
        colorIndex: widget.prefs.avatarColorIndex,
      ),
    ];
  }

  void _loadGroup(PlayerListGroup group) {
    setState(() {
      final incoming = List<String>.from(group.players);
      if (widget.prefs.randomizePlayerList) {
        incoming.shuffle();
      }
      for (final name in incoming) {
        if (_players.length >= widget.game.maxPlayers) break;
        if (!_players.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
          _players.add(Player(
            id: 'p_${DateTime.now().microsecondsSinceEpoch}_${_players.length}',
            name: name,
            colorIndex: _players.length + 1,
          ));
        }
      }
      if (widget.prefs.randomizePlayerList && _players.length > 1) {
        _players.shuffle();
      }
      _playerListPromptDismissed = true;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _players.length >= widget.game.maxPlayers) return;
    setState(() {
      _players.add(Player(
        id: 'p_${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        colorIndex: _players.length,
      ));
      _nameCtrl.clear();
    });
  }

  void _removePlayer(int idx) {
    if (idx == 0 || _players.length <= 1) return;
    setState(() => _players.removeAt(idx));
  }

  void _start() {
    if (_players.length < widget.game.minPlayers) return;
    Navigator.of(context).pop(_players);
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);
    final canAdd = _players.length < widget.game.maxPlayers;
    final canStart = _players.length >= widget.game.minPlayers;
    final nonEmptyLists = widget.prefs.playerLists
        .where((g) => g.players.isNotEmpty)
        .toList();
    final showPlayerListPrompt = widget.prefs.usePlayerList &&
        nonEmptyLists.isNotEmpty &&
        !_playerListPromptDismissed;

    int projectedTotal(PlayerListGroup g) {
      final meLower = widget.prefs.playerName.toLowerCase();
      final extra = g.players.where((n) => n.toLowerCase() != meLower).length;
      return 1 + extra;
    }

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      resizeToAvoidBottomInset: false,
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: widget.game.title,
              subtitle: 'Pass & Play · ${widget.game.playerRange}',
              accent: widget.game.accent,
              onClose: () => Navigator.of(context).pop(),
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle,
                      size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                physics: const BouncingScrollPhysics(),
                children: [
                  if (showPlayerListPrompt) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: widget.game.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: widget.game.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(CupertinoIcons.person_3_fill,
                                  size: 18, color: widget.game.accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Start with a Player List?',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(24, 24),
                                onPressed: () => setState(
                                    () => _playerListPromptDismissed = true),
                                child: Icon(CupertinoIcons.xmark,
                                    size: 16, color: secondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final group in nonEmptyLists) ...[
                                Builder(builder: (_) {
                                  final total = projectedTotal(group);
                                  final compatible =
                                      total >= widget.game.minPlayers &&
                                          total <= widget.game.maxPlayers;
                                  return GestureDetector(
                                    onTap: compatible
                                        ? () => _loadGroup(group)
                                        : null,
                                    child: Opacity(
                                      opacity: compatible ? 1.0 : 0.45,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: compatible
                                              ? widget.game.accent
                                              : chip,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          compatible
                                              ? '${group.name} ($total)'
                                              : '${group.name} · Incompatible ($total/${widget.game.playerRange})',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: compatible
                                                ? CupertinoColors.white
                                                : secondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (canAdd) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: border, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoTextField(
                              controller: _nameCtrl,
                              placeholder: 'Add player name…',
                              placeholderStyle: TextStyle(color: secondary),
                              style: TextStyle(color: primary, fontSize: 15),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: chip,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              onSubmitted: (_) => _addPlayer(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GlassButton.custom(
                            onTap: _addPlayer,
                            width: 72,
                            height: 40,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: widget.game.accent,
                            child: const Text(
                              'Add',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: CupertinoColors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  Text(
                    'PLAYERS (${_players.length}/${widget.game.maxPlayers})',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: secondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GlassGroupedSection(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    margin: EdgeInsets.zero,
                    children: [
                      for (var i = 0; i < _players.length; i++)
                        GlassListTile(
                          leading: PlayerAvatar(player: _players[i], size: 38),
                          title: Text(
                            _players[i].name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                          trailing: i > 0
                              ? CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(28, 28),
                                  onPressed: () => _removePlayer(i),
                                  child: const Icon(
                                    CupertinoIcons.minus_circle_fill,
                                    size: 20,
                                    color: LokalTheme.red,
                                  ),
                                )
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: GlassButton.custom(
                enabled: canStart,
                onTap: canStart ? _start : () {},
                width: double.infinity,
                height: 52,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.prominent,
                tintColor: canStart ? widget.game.accent : secondary,
                child: Text(
                  canStart
                      ? 'Start ${widget.game.title}'
                      : 'Need ${widget.game.minPlayers}+ Players (${_players.length}/${widget.game.minPlayers})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
